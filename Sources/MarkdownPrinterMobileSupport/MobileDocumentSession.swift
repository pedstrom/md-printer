#if canImport(UIKit)
import Combine
import Darwin
import Foundation
import MarkdownPrinterCore

public enum MobilePDFPreparationState: Equatable, Sendable {
    case idle
    case preparing
    case ready
    case failed(String)
}

public enum MobileDocumentSessionError: LocalizedError, Equatable, Sendable {
    case noDocument
    case documentChangedDuringExport

    public var errorDescription: String? {
        switch self {
        case .noDocument: return "No Markdown document is open."
        case .documentChangedDuringExport: return "The document kept changing. Try exporting again when it finishes updating."
        }
    }
}

@MainActor
public final class MobileDocumentSession: ObservableObject {
    @Published public private(set) var document: MarkdownDocument?
    @Published public private(set) var presentation: MobileMarkdownPresentation?
    @Published public private(set) var sourceURL: URL?
    @Published public private(set) var pdfState: MobilePDFPreparationState = .idle
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var permissionRequest: MobileDocumentPermissionRequest?
    @Published public private(set) var revision: UInt64 = 0
    @Published public private(set) var documentRevision: UInt64 = 0
    @Published public private(set) var remoteImageRevision: UInt64 = 0
    @Published public private(set) var downloadingRemoteImageSources = Set<String>()
    @Published public private(set) var sourceTemporarilyUnavailable = false

    public static let automaticRemoteImageDownloadsKey = "mobileAutomaticallyDownloadRemoteImages"

    public var title: String { presentation?.title ?? sourceURL?.lastPathComponent ?? "Markdown Printer" }
    public let remoteImageCache: RemoteImageCache

    private let presenter: MobileMarkdownPresenter
    private let loader: MobileDocumentLoader
    private let directoryAccessStore: MobileDirectoryAccessStore
    private let pdfProvider: @MainActor (MarkdownDocument) async throws -> Data
    private let remoteImageDownloader: any RemoteImageDownloading
    private var securityLease: SecurityScopedResourceLease?
    private var cachedPDF: (revision: UInt64, data: Data)?
    private var pdfTask: PDFRender?
    private var pdfGeneration: UInt64 = 0
    private var sourceRequest: UInt64 = 0
    private var explicitlyLoading = false
    private var refreshing = false
    private var sourceVersion: MobileFileVersion?
    private var localImageVersions: [URL: MobileFileVersion?] = [:]
    private var automaticRemoteImageDownloads = true
    private var remoteDownloads: [String: RemoteDownload] = [:]

    public init(
        document: MarkdownDocument? = nil,
        sourceURL: URL? = nil,
        presenter: MobileMarkdownPresenter = MobileMarkdownPresenter(),
        loader: MobileDocumentLoader = MobileDocumentLoader(),
        directoryAccessStore: MobileDirectoryAccessStore = .shared,
        pdfConfiguration: MobilePDFConfiguration = .letter,
        remoteImageCache: RemoteImageCache = .applicationDefault,
        remoteImageDownloader: (any RemoteImageDownloading)? = nil
    ) {
        self.presenter = presenter
        self.loader = loader
        self.directoryAccessStore = directoryAccessStore
        self.remoteImageCache = remoteImageCache
        self.remoteImageDownloader = remoteImageDownloader
            ?? RemoteImageDownloader(cache: remoteImageCache)
        let exporter = MobilePDFExporter(
            configuration: pdfConfiguration,
            remoteImageCache: remoteImageCache
        )
        self.pdfProvider = { document in
            try await exporter.pdfData(for: document)
        }
        if let document {
            apply(document, sourceURL: sourceURL ?? document.sourceURL)
        }
    }

    init(
        document: MarkdownDocument? = nil,
        sourceURL: URL? = nil,
        presenter: MobileMarkdownPresenter = MobileMarkdownPresenter(),
        loader: MobileDocumentLoader = MobileDocumentLoader(),
        directoryAccessStore: MobileDirectoryAccessStore = .shared,
        remoteImageCache: RemoteImageCache = .applicationDefault,
        remoteImageDownloader: (any RemoteImageDownloading)? = nil,
        pdfProvider: @escaping @MainActor (MarkdownDocument) async throws -> Data
    ) {
        self.presenter = presenter
        self.loader = loader
        self.directoryAccessStore = directoryAccessStore
        self.remoteImageCache = remoteImageCache
        self.remoteImageDownloader = remoteImageDownloader
            ?? RemoteImageDownloader(cache: remoteImageCache)
        self.pdfProvider = pdfProvider
        if let document {
            apply(document, sourceURL: sourceURL ?? document.sourceURL)
        }
    }

    public func load(url: URL) async {
        let target = MarkdownLinkTarget.localTarget(from: url)
        if let target, target.fragment != nil { MobileSectionNavigation.shared.enqueue(target) }
        let url = target?.fileURL ?? url
        sourceRequest &+= 1
        let request = sourceRequest
        explicitlyLoading = true
        defer {
            if request == sourceRequest { explicitlyLoading = false }
        }
        cancelPDFGeneration()
        errorMessage = nil
        permissionRequest = nil
        directoryAccessStore.activateStoredAccess(containing: url)
        let nextLease = SecurityScopedResourceLease(url: url)
        let version = MobileFileVersion(url: url)
        do {
            let document = try await loader.load(at: url)
            guard !Task.isCancelled, request == sourceRequest else { return }
            securityLease = nextLease
            install(document, sourceURL: url, version: version)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, request == sourceRequest else { return }
            if let accessError = error as? MobileDocumentAccessError,
               case .permissionRequired = accessError {
                permissionRequest = MobileDocumentPermissionRequest(url: url)
            }
            errorMessage = error.localizedDescription
        }
    }

    public func monitorOpenFiles() async {
        while !Task.isCancelled {
            await refreshIfChanged()
            do { try await Task.sleep(for: .seconds(3)) }
            catch { return }
        }
    }

    public func refreshIfChanged() async {
        guard !Task.isCancelled, !explicitlyLoading, !refreshing,
              let sourceURL, let document else { return }
        let request = sourceRequest
        guard let version = MobileFileVersion(url: sourceURL) else {
            sourceTemporarilyUnavailable = true
            return
        }
        if version != sourceVersion || sourceTemporarilyUnavailable {
            refreshing = true
            defer { refreshing = false }
            do {
                let refreshed = try await loader.load(at: sourceURL)
                guard !Task.isCancelled, sourceRequest == request else { return }
                if refreshed.markdown == document.markdown
                    && refreshed.sourceModificationDate == document.sourceModificationDate {
                    sourceVersion = version
                    sourceTemporarilyUnavailable = false
                } else {
                    install(refreshed, sourceURL: sourceURL, version: version, resetErrors: false)
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, sourceRequest == request else { return }
                // Background loss is recoverable. Keep the current document and retry
                // on the next poll; explicit user-initiated opens still surface errors.
                sourceTemporarilyUnavailable = true
                return
            }
        }

        let versions = localImageVersions.keys.reduce(into: [URL: MobileFileVersion?]()) {
            $0.updateValue(MobileFileVersion(url: $1), forKey: $1)
        }
        if versions != localImageVersions {
            localImageVersions = versions
            imagesDidChange()
        }
    }

    public func apply(_ document: MarkdownDocument, sourceURL: URL? = nil) {
        sourceRequest &+= 1
        explicitlyLoading = false
        cancelPDFGeneration()
        let resolvedURL = sourceURL ?? document.sourceURL
        install(document, sourceURL: resolvedURL, version: resolvedURL.flatMap(MobileFileVersion.init(url:)))
    }

    private func install(
        _ document: MarkdownDocument,
        sourceURL: URL?,
        version: MobileFileVersion?,
        resetErrors: Bool = true
    ) {
        let resolvedURL = sourceURL ?? document.sourceURL
        let resolvedDocument = MarkdownDocument(
            sourceURL: resolvedURL,
            sourceModificationDate: document.sourceModificationDate,
            title: document.title,
            markdown: document.markdown,
            blocks: document.blocks
        )
        revision &+= 1
        documentRevision &+= 1
        self.document = resolvedDocument
        self.sourceURL = resolvedURL
        presentation = presenter.prepare(document: resolvedDocument)
        sourceVersion = version
        sourceTemporarilyUnavailable = false
        localImageVersions = MobileImageResolver.localURLs(in: resolvedDocument).reduce(into: [:]) {
            $0.updateValue(MobileFileVersion(url: $1), forKey: $1)
        }
        let retained = Set(RemoteImageCatalog.references(in: resolvedDocument).map(\.source))
        for source in Array(remoteDownloads.keys) where !retained.contains(source) {
            cancelRemoteDownload(source)
        }
        invalidateRenderedPDF()
        if resetErrors {
            errorMessage = nil
            permissionRequest = nil
        }
    }

    public var remoteImageReferences: [RemoteImageReference] {
        document.map(RemoteImageCatalog.references) ?? []
    }

    public var uncachedRemoteImageSources: [String] {
        remoteImageReferences
            .map(\.source)
            .filter { remoteImageCache.cachedFileURL(for: $0) == nil }
    }

    public func authorizeDirectory(_ directoryURL: URL) throws {
        guard let permissionRequest else {
            throw MobileDirectoryAccessError.noPendingRequest
        }
        guard MobileDirectoryAuthorization.contains(permissionRequest.url, within: directoryURL) else {
            throw MobileDirectoryAccessError.wrongFolder(permissionRequest.filename)
        }
        try directoryAccessStore.authorize(directoryURL: directoryURL)
    }

    public func pdfData() async throws -> Data {
        let generation = pdfGeneration
        var retriesRemaining = 3
        while generation == pdfGeneration {
            try Task.checkCancellation()
            guard let document else { throw MobileDocumentSessionError.noDocument }
            if let cachedPDF, cachedPDF.revision == revision {
                pdfState = .ready
                return cachedPDF.data
            }

            let pending: PDFRender
            if let pdfTask {
                pending = pdfTask
            } else {
                pdfState = .preparing
                let provider = pdfProvider
                pending = PDFRender(revision: revision, task: Task { try await provider(document) })
                pdfTask = pending
            }
            let result = await pending.task.result
            guard generation == pdfGeneration else { throw CancellationError() }

            if pdfTask?.id == pending.id {
                pdfTask = nil
                if pending.revision == revision {
                    switch result {
                    case let .success(data):
                        cachedPDF = (pending.revision, data)
                        pdfState = .ready
                    case let .failure(error):
                        if error is CancellationError {
                            pdfState = .idle
                        } else {
                            pdfState = .failed(error.localizedDescription)
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
            try Task.checkCancellation()
            // Invalidation from a changed file or image keeps the user's
            // Share/Print request alive but never returns an older PDF.
            if pending.revision == revision { return try result.get() }
            guard retriesRemaining > 0 else {
                if pdfTask == nil { pdfState = .idle }
                throw MobileDocumentSessionError.documentChangedDuringExport
            }
            retriesRemaining -= 1
        }
        throw CancellationError()
    }

    public func cancelPDFGeneration() {
        pdfGeneration &+= 1
        pdfTask?.task.cancel()
        pdfTask = nil
        if pdfState == .preparing { pdfState = .idle }
    }

    private func invalidateRenderedPDF() {
        cachedPDF = nil
        if let pdfTask {
            pdfTask.task.cancel()
        } else {
            pdfState = .idle
        }
    }

    public func downloadRemoteImage(source: String) async {
        guard remoteImageReferences.contains(where: { $0.source == source }),
              remoteImageCache.cachedFileURL(for: source) == nil else { return }
        let request = sourceRequest
        let documentRevision = documentRevision
        errorMessage = nil
        let result = await startRemoteDownload(source, manual: true).value
        guard !Task.isCancelled, request == sourceRequest, documentRevision == self.documentRevision,
              case let .failure(message) = result else { return }
        errorMessage = message
    }

    public func downloadAllRemoteImages() async {
        let sources = uncachedRemoteImageSources
        guard !sources.isEmpty else { return }
        let request = sourceRequest
        let documentRevision = documentRevision
        errorMessage = nil
        let downloads = sources.map { startRemoteDownload($0, manual: true) }
        var failures = 0
        for download in downloads {
            if case .failure = await download.value { failures += 1 }
        }
        guard !Task.isCancelled, request == sourceRequest, documentRevision == self.documentRevision,
              failures > 0 else { return }
        errorMessage = failures == 1
            ? "One remote image could not be downloaded."
            : "\(failures) remote images could not be downloaded."
    }

    public func loadRemoteImagesIfAvailable(automaticallyDownload: Bool = true) async {
        guard !Task.isCancelled else { return }
        automaticRemoteImageDownloads = automaticallyDownload
        if !automaticallyDownload {
            for source in Array(remoteDownloads.keys) where remoteDownloads[source]?.manual == false {
                cancelRemoteDownload(source)
            }
            return
        }
        let downloads = uncachedRemoteImageSources.map { startRemoteDownload($0, manual: false) }
        for download in downloads { _ = await download.value }
    }

    private func startRemoteDownload(_ source: String, manual: Bool) -> Task<RemoteDownloadOutcome, Never> {
        if var existing = remoteDownloads[source] {
            if manual {
                existing.manual = true
                remoteDownloads[source] = existing
            }
            return existing.task
        }
        let id = UUID()
        let downloader = remoteImageDownloader
        let task = Task { [weak self] in
            let result: RemoteDownloadOutcome
            do {
                _ = try await downloader.download(source: source)
                result = Task.isCancelled ? .cancelled : .success
            } catch {
                result = Task.isCancelled || error is CancellationError
                    ? .cancelled : .failure(error.localizedDescription)
            }
            self?.finishRemoteDownload(source, id: id, result: result)
            return result
        }
        remoteDownloads[source] = RemoteDownload(id: id, manual: manual, task: task)
        downloadingRemoteImageSources.insert(source)
        return task
    }

    private func cancelRemoteDownload(_ source: String) {
        remoteDownloads.removeValue(forKey: source)?.task.cancel()
        downloadingRemoteImageSources.remove(source)
    }

    private func finishRemoteDownload(_ source: String, id: UUID, result: RemoteDownloadOutcome) {
        guard let download = remoteDownloads[source], download.id == id else { return }
        remoteDownloads.removeValue(forKey: source)
        downloadingRemoteImageSources.remove(source)
        if case .success = result,
           (download.manual || automaticRemoteImageDownloads),
           remoteImageReferences.contains(where: { $0.source == source }) {
            imagesDidChange()
        }
    }

    private func imagesDidChange() {
        revision &+= 1
        remoteImageRevision &+= 1
        invalidateRenderedPDF()
    }

    public func clearError() {
        errorMessage = nil
    }
}
private struct PDFRender {
    let id = UUID()
    let revision: UInt64
    let task: Task<Data, Error>
}

private enum RemoteDownloadOutcome: Sendable {
    case success
    case failure(String)
    case cancelled
}

private struct RemoteDownload {
    let id: UUID
    var manual: Bool
    let task: Task<RemoteDownloadOutcome, Never>
}

private struct MobileFileVersion: Equatable {
    private let device: dev_t
    private let inode: ino_t
    private let size: off_t
    private let modifiedSeconds: Int
    private let modifiedNanoseconds: Int
    private let changedSeconds: Int
    private let changedNanoseconds: Int

    init?(url: URL) {
        var info = stat()
        guard stat(url.path, &info) == 0 else { return nil }
        device = info.st_dev
        inode = info.st_ino
        size = info.st_size
        modifiedSeconds = info.st_mtimespec.tv_sec
        modifiedNanoseconds = info.st_mtimespec.tv_nsec
        changedSeconds = info.st_ctimespec.tv_sec
        changedNanoseconds = info.st_ctimespec.tv_nsec
    }
}
#endif

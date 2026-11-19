import AppKit
import Combine
import Darwin
import Foundation
import MarkdownPrinterCore

@MainActor
public final class DocumentSession: ObservableObject {
    @Published public private(set) var renderedSnapshot: RenderedDocumentSnapshot?
    @Published public private(set) var originalSnapshot: OriginalDocumentSnapshot?
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var isSourceUnavailable = false
    public static let sourceUnavailableMessage = "Source file unavailable. Showing the last rendered version."
    @Published public private(set) var isPreparingDocument = false
    @Published public private(set) var downloadingRemoteImageSources = Set<String>()

    public private(set) var renderer: MarkdownRenderer
    public private(set) var exporter: PDFExporter
    public let wordExporter: WordExporter
    public let remoteImageCache: RemoteImageCache
    @Published public private(set) var activePageSetup: DocumentPageSetup
    @Published public private(set) var hasExplicitPageSetup = false
    private let baseRendererConfiguration: RendererConfiguration
    private let pagePreferences: PagePreferences?
    private var preferenceObservation: AnyCancellable?
    private let imagePreferences: ImagePreferences?
    private var imagePreferenceObservation: AnyCancellable?
    private var automaticImageTasks: [String: Task<Void, Never>] = [:]
    private var automaticImageDocument: MarkdownDocument?
    private var attemptedAutomaticImageSources = Set<String>()
    private let sourceMonitorFactory: (URL, @escaping () -> Void) -> SourceChangeMonitoring
    private let remoteImageDownloader: any RemoteImageDownloading
    private var sourceMonitor: SourceChangeMonitoring?
    private var sourceMonitoringRequested = false
    private var sourceMonitorLifetime: SourceMonitorLifetime?
    private var monitoredSourceURL: URL?
    private var sourceUnavailableSince: TimeInterval?
    private var pendingSourceRetry: DispatchWorkItem?
    private var renderedLocalImages: [URL: LocalImageFileVersion] = [:]
    private var localImageMonitor: Task<Void, Never>?
    private let sourceRecoveryGraceInterval: TimeInterval
    private var requestedDocument: MarkdownDocument?
    private var requestedPageSetup: DocumentPageSetup?
    private var requestedExplicitPageSetup: Bool?
    private var needsImageRefresh = false
    private var committedOriginalSnapshot: OriginalDocumentSnapshot?
    private var nextOriginalRevision: UInt64 = 0
    private var nextRenderRevision: UInt64 = 0
    private var nextPreparationRevision: UInt64 = 0

    public init(
        renderer: MarkdownRenderer = MarkdownRenderer(),
        exporter: PDFExporter? = nil,
        wordExporter: WordExporter? = nil,
        pagePreferences: PagePreferences? = nil,
        imagePreferences: ImagePreferences? = nil,
        remoteImageCache: RemoteImageCache = .applicationDefault,
        remoteImageDownloader: (any RemoteImageDownloading)? = nil
    ) {
        baseRendererConfiguration = renderer.configuration
        self.pagePreferences = pagePreferences
        self.imagePreferences = imagePreferences
        self.remoteImageCache = remoteImageCache
        self.remoteImageDownloader = remoteImageDownloader
            ?? RemoteImageDownloader(cache: remoteImageCache)
        let initialPageSetup = pagePreferences?.defaultPageSetup ?? .letter
        activePageSetup = initialPageSetup
        let configuredRenderer = MarkdownRenderer(
            configuration: pagePreferences == nil
                ? renderer.configuration
                : renderer.configuration.applying(initialPageSetup),
            remoteImageCache: remoteImageCache
        )
        self.renderer = configuredRenderer
        self.exporter = exporter ?? PDFExporter(
            configuration: configuredRenderer.configuration,
            pageSetup: initialPageSetup
        )
        self.wordExporter = wordExporter ?? WordExporter()
        self.sourceMonitorFactory = { url, onChange in
            SourceFileMonitor(sourceURL: url, onChange: onChange)
        }
        sourceRecoveryGraceInterval = 2
        observePagePreferences()
        observeImagePreferences()
    }

    init(
        renderer: MarkdownRenderer = MarkdownRenderer(),
        exporter: PDFExporter? = nil,
        wordExporter: WordExporter? = nil,
        pagePreferences: PagePreferences? = nil,
        imagePreferences: ImagePreferences? = nil,
        remoteImageCache: RemoteImageCache = .applicationDefault,
        remoteImageDownloader: (any RemoteImageDownloading)? = nil,
        sourceMonitorFactory: @escaping (URL, @escaping () -> Void) -> SourceChangeMonitoring,
        sourceRecoveryGraceInterval: TimeInterval = 2
    ) {
        baseRendererConfiguration = renderer.configuration
        self.pagePreferences = pagePreferences
        self.imagePreferences = imagePreferences
        self.remoteImageCache = remoteImageCache
        self.remoteImageDownloader = remoteImageDownloader
            ?? RemoteImageDownloader(cache: remoteImageCache)
        let initialPageSetup = pagePreferences?.defaultPageSetup ?? .letter
        activePageSetup = initialPageSetup
        let configuredRenderer = MarkdownRenderer(
            configuration: pagePreferences == nil
                ? renderer.configuration
                : renderer.configuration.applying(initialPageSetup),
            remoteImageCache: remoteImageCache
        )
        self.renderer = configuredRenderer
        self.exporter = exporter ?? PDFExporter(
            configuration: configuredRenderer.configuration,
            pageSetup: initialPageSetup
        )
        self.wordExporter = wordExporter ?? WordExporter()
        self.sourceMonitorFactory = sourceMonitorFactory
        self.sourceRecoveryGraceInterval = sourceRecoveryGraceInterval
        observePagePreferences()
        observeImagePreferences()
    }

    public var document: MarkdownDocument? {
        renderedSnapshot?.document
    }

    public var renderedText: NSAttributedString {
        renderedSnapshot?.renderedText ?? NSAttributedString(string: "")
    }

    public var renderedPDFData: Data? {
        renderedSnapshot?.pdfData
    }

    public var title: String {
        document?.title ?? "Markdown Printer"
    }

    public var hasDocument: Bool {
        document != nil
    }

    public var remoteImageReferences: [RemoteImageReference] {
        document.map(RemoteImageCatalog.references) ?? []
    }

    public var uncachedRemoteImageSources: [String] {
        remoteImageReferences
            .map(\.source)
            .filter { remoteImageCache.cachedFileURL(for: $0) == nil }
    }

    public var suggestedPDFFileName: String {
        suggestedFileName(for: .pdf)
    }

    public var suggestedWordFileName: String {
        suggestedFileName(for: .word)
    }

    public func suggestedFileName(for format: ExportFormat) -> String {
        if let sourceURL = document?.sourceURL {
            return sourceURL.deletingPathExtension().lastPathComponent + ".\(format.pathExtension)"
        }

        let fallback = title
            .components(separatedBy: CharacterSet(charactersIn: "/:"))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let baseName = fallback.isEmpty ? "Untitled" : fallback
        if baseName.lowercased().hasSuffix(".\(format.pathExtension)") {
            return baseName
        }
        let lowercasedBaseName = baseName.lowercased()
        let nameWithoutExportExtension = ExportFormat.allCases.contains {
            lowercasedBaseName.hasSuffix(".\($0.pathExtension)")
        } ? (baseName as NSString).deletingPathExtension : baseName
        return nameWithoutExportExtension + ".\(format.pathExtension)"
    }

    public func load(url: URL) {
        do {
            let accessesSecurityScopedResource = url.startAccessingSecurityScopedResource()
            defer {
                if accessesSecurityScopedResource { url.stopAccessingSecurityScopedResource() }
            }
            try apply(MarkdownDocument.load(from: url))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func load(data: Data, suggestedTitle: String = "Untitled") {
        do {
            try apply(MarkdownDocument.decode(data: data, suggestedTitle: suggestedTitle))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public var hasOriginal: Bool { originalSnapshot != nil }

    public func setOriginalSnapshot(
        _ snapshot: OriginalDocumentSnapshot?,
        expectedSourceURL: URL? = nil
    ) async throws {
        if let expectedSourceURL,
           (requestedDocument ?? document)?.sourceURL?.standardizedFileURL != expectedSourceURL.standardizedFileURL {
            throw CancellationError()
        }
        let priorOriginal = committedOriginalSnapshot
        nextOriginalRevision &+= 1
        let originalRevision = nextOriginalRevision
        originalSnapshot = snapshot
        guard let document = requestedDocument ?? document else {
            committedOriginalSnapshot = snapshot
            return
        }
        do {
            try await rebuildAsync(document: document, pageSetup: requestedPageSetup ?? activePageSetup)
            try Task.checkCancellation()
        }
        catch {
            guard originalRevision == nextOriginalRevision else { return }
            originalSnapshot = priorOriginal
            // A refresh can adopt a pending original before its owning task is
            // cancelled. Repair in a fresh task so cancellation cannot prevent
            // restoring the last successful comparison on the newest document.
            if error is CancellationError {
                nextOriginalRevision &+= 1
                let repairRevision = nextOriginalRevision
                let repair = Task { [self] in
                    guard repairRevision == nextOriginalRevision,
                          let latest = requestedDocument ?? self.document else { return }
                    try await rebuildAsync(document: latest, pageSetup: requestedPageSetup ?? activePageSetup)
                }
                try await repair.value
            }
            throw error
        }
    }

    private func prepareOriginal(for document: MarkdownDocument) throws {
        requestedDocument = document
        if let pending = try DocumentOriginalCoordinator.shared.register(self, for: document.sourceURL) {
            nextOriginalRevision &+= 1
            originalSnapshot = pending
        }
    }

    public func apply(_ document: MarkdownDocument) throws {
        try prepareOriginal(for: document)
        try rebuild(document: document, pageSetup: activePageSetup)
    }

    public func applyAsync(_ document: MarkdownDocument) async throws {
        try prepareOriginal(for: document)
        try await rebuildAsync(document: document, pageSetup: requestedPageSetup ?? activePageSetup)
    }

    public func applyExplicitPageSetup(_ pageSetup: DocumentPageSetup) throws {
        if let document = requestedDocument ?? document {
            try rebuild(document: document, pageSetup: pageSetup, explicit: true)
        } else {
            activePageSetup = pageSetup
            hasExplicitPageSetup = true
        }
    }

    public func clearPageSetupOverride() throws {
        let pageSetup = pagePreferences?.defaultPageSetup ?? .letter
        if let document = requestedDocument ?? document {
            try rebuild(document: document, pageSetup: pageSetup, explicit: false)
        } else {
            activePageSetup = pageSetup
            hasExplicitPageSetup = false
        }
    }

    public func applyExplicitPageSetupAsync(_ pageSetup: DocumentPageSetup) async throws {
        if let document = requestedDocument ?? document {
            try await rebuildAsync(document: document, pageSetup: pageSetup, explicit: true)
        } else {
            activePageSetup = pageSetup
            hasExplicitPageSetup = true
        }
    }

    public func clearPageSetupOverrideAsync() async throws {
        let pageSetup = pagePreferences?.defaultPageSetup ?? .letter
        if let document = requestedDocument ?? document {
            try await rebuildAsync(document: document, pageSetup: pageSetup, explicit: false)
        } else {
            activePageSetup = pageSetup
            hasExplicitPageSetup = false
        }
    }

    private func rebuild(
        document: MarkdownDocument,
        pageSetup: DocumentPageSetup,
        explicit: Bool? = nil,
        footers: ResolvedFooterConfiguration? = nil,
        clearsError: Bool = true
    ) throws {
        requestedDocument = document
        requestedPageSetup = nil
        requestedExplicitPageSetup = nil
        nextPreparationRevision &+= 1
        isPreparingDocument = false
        try renderPreview(document: document, pageSetup: pageSetup, explicit: explicit, footers: footers, clearsError: clearsError)
    }

    private func renderPreview(
        document: MarkdownDocument,
        pageSetup: DocumentPageSetup,
        explicit: Bool? = nil,
        footers: ResolvedFooterConfiguration? = nil,
        clearsError: Bool
    ) throws {
        let nextConfiguration = baseRendererConfiguration.applying(pageSetup)
        let nextRenderer = MarkdownRenderer(
            configuration: nextConfiguration,
            remoteImageCache: remoteImageCache
        )
        let nextExporter = PDFExporter(
            configuration: nextConfiguration,
            pageSetup: pageSetup
        )
        let prepared = prepareDocumentText(document, original: originalSnapshot?.document, renderer: nextRenderer)
        let footers = footers ?? pagePreferences?.resolvedFooters(for: document, original: originalSnapshot?.document)
            ?? ResolvedFooterConfiguration()
        let nextPDF = try nextExporter.render(from: prepared.value, footers: footers, decorations: prepared.decorations, reviewItems: prepared.reviewItems)
        nextRenderRevision &+= 1
        renderer = nextRenderer
        exporter = nextExporter
        activePageSetup = pageSetup
        if let explicit { hasExplicitPageSetup = explicit }
        renderedLocalImages = prepared.localImages
        renderedSnapshot = RenderedDocumentSnapshot(
            document: document,
            renderedText: prepared.value,
            pdfData: nextPDF.data,
            sectionDestinations: nextPDF.sectionDestinations,
            pageSetup: pageSetup,
            footers: footers,
            revision: nextRenderRevision,
            decorations: prepared.decorations,
            reviewItems: prepared.reviewItems, reviewDestinations: nextPDF.reviewDestinations, baseline: originalSnapshot
        )
        committedOriginalSnapshot = originalSnapshot
        if clearsError { errorMessage = nil }
        documentSourceDidCommit()
        scheduleAutomaticImageDownloads()
    }

    private func rebuildAsync(
        document: MarkdownDocument,
        pageSetup: DocumentPageSetup,
        explicit: Bool? = nil,
        footers: ResolvedFooterConfiguration? = nil,
        clearsError: Bool = true
    ) async throws {
        requestedDocument = document
        let explicit = explicit ?? requestedExplicitPageSetup
        requestedPageSetup = pageSetup
        requestedExplicitPageSetup = explicit
        nextPreparationRevision &+= 1
        let preparationRevision = nextPreparationRevision
        isPreparingDocument = true
        defer {
            if preparationRevision == nextPreparationRevision {
                isPreparingDocument = false
                requestedPageSetup = nil
                requestedExplicitPageSetup = nil
            }
        }
        let nextConfiguration = baseRendererConfiguration.applying(pageSetup)
        let original = originalSnapshot
        let resolvedFooters = footers ?? pagePreferences?.resolvedFooters(for: document, original: original?.document)
            ?? ResolvedFooterConfiguration()
        let job = DocumentAttributedTextJob(
            document: document,
            configuration: nextConfiguration,
            remoteImageCache: remoteImageCache,
            original: original?.document
        )
        var preparedText: PreparedAttributedText
        var pdf: PDFRenderResult
        while true {
            needsImageRefresh = false
            do {
                preparedText = try await Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    return job.run()
                }.value
                try Task.checkCancellation()
                guard preparationRevision == nextPreparationRevision else { return }
                if needsImageRefresh { continue }

                pdf = try await PDFExporter(
                    configuration: nextConfiguration,
                    pageSetup: pageSetup
                ).renderAsync(from: preparedText.value, footers: resolvedFooters, decorations: preparedText.decorations, reviewItems: preparedText.reviewItems)
                try Task.checkCancellation()
            } catch {
                if error is CancellationError { throw error }
                guard preparationRevision == nextPreparationRevision else { return }
                throw error
            }
            guard preparationRevision == nextPreparationRevision else { return }
            if !needsImageRefresh { break }
        }

        nextRenderRevision &+= 1
        renderer = MarkdownRenderer(
            configuration: nextConfiguration,
            remoteImageCache: remoteImageCache
        )
        exporter = PDFExporter(configuration: nextConfiguration, pageSetup: pageSetup)
        activePageSetup = pageSetup
        if let explicit { hasExplicitPageSetup = explicit }
        renderedLocalImages = preparedText.localImages
        renderedSnapshot = RenderedDocumentSnapshot(
            document: document,
            renderedText: preparedText.value,
            pdfData: pdf.data,
            sectionDestinations: pdf.sectionDestinations,
            pageSetup: pageSetup,
            footers: resolvedFooters,
            revision: nextRenderRevision,
            decorations: preparedText.decorations,
            reviewItems: preparedText.reviewItems, reviewDestinations: pdf.reviewDestinations, baseline: original
        )
        committedOriginalSnapshot = original
        if clearsError { errorMessage = nil }
        documentSourceDidCommit()
        scheduleAutomaticImageDownloads()
    }

    @discardableResult
    public func synchronize(with document: MarkdownDocument) throws -> Bool {
        let document = preservingKnownModificationDate(in: document)
        guard document != self.document else { return false }
        try apply(document)
        return true
    }

    @discardableResult
    public func synchronizeAsync(with document: MarkdownDocument) async throws -> Bool {
        let document = preservingKnownModificationDate(in: document)
        guard document != self.document else { return false }
        try await applyAsync(document)
        return true
    }

    private func preservingKnownModificationDate(
        in document: MarkdownDocument
    ) -> MarkdownDocument {
        guard document.sourceModificationDate == nil,
              document.sourceURL?.standardizedFileURL == self.document?.sourceURL?.standardizedFileURL,
              let knownDate = self.document?.sourceModificationDate
        else { return document }
        return MarkdownDocument(
            sourceURL: document.sourceURL,
            sourceModificationDate: knownDate,
            title: document.title,
            markdown: document.markdown,
            blocks: document.blocks
        )
    }

    public func startMonitoringSourceChanges() {
        sourceMonitoringRequested = true
        guard let sourceURL = document?.sourceURL else { return }
        if sourceMonitor?.sourceURL == sourceURL.standardizedFileURL,
           sourceMonitor?.isMonitoring == true {
            reloadSourceIfChanged()
            return
        }

        stopMonitoringSourceChanges()
        sourceMonitoringRequested = true
        let monitor = sourceMonitorFactory(sourceURL) { [weak self] in
            self?.reloadSourceIfChanged()
        }
        sourceMonitor = monitor
        monitoredSourceURL = sourceURL.standardizedFileURL
        sourceMonitorLifetime = SourceMonitorLifetime(monitor: monitor)
        monitor.start()
        reloadSourceIfChanged()
        updateLocalImageMonitoring()
    }

    public func stopMonitoringSourceChanges() {
        sourceMonitoringRequested = false
        sourceMonitor?.stop()
        sourceMonitorLifetime?.cancel()
        sourceMonitorLifetime = nil
        sourceMonitor = nil
        monitoredSourceURL = nil
        localImageMonitor?.cancel()
        localImageMonitor = nil
        clearSourceRecovery()
    }

    private func reloadSourceIfChanged() {
        guard let monitor = sourceMonitor, monitor.isMonitoring,
              document?.sourceURL?.standardizedFileURL == monitoredSourceURL
        else { return }
        let sourceURL = monitor.sourceURL
        do {
            let accessesSecurityScopedResource = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if accessesSecurityScopedResource { sourceURL.stopAccessingSecurityScopedResource() }
            }
            let nextDocument = preservingKnownModificationDate(in: try MarkdownDocument.load(from: sourceURL))
            if nextDocument != document {
                if hasOriginal {
                    Task {
                        do { try await rebuildAsync(document: nextDocument, pageSetup: requestedPageSetup ?? activePageSetup) }
                        catch { report(error: error) }
                    }
                } else {
                    try rebuild(document: nextDocument, pageSetup: activePageSetup, clearsError: false)
                }
            }
            monitor.start()
            clearSourceRecovery()
        } catch {
            scheduleSourceRecovery()
        }
    }

    private func documentSourceDidCommit() {
        DocumentOriginalCoordinator.shared.updateRegistration(self, for: document?.sourceURL)
        updateLocalImageMonitoring()
        guard sourceMonitor?.isMonitoring == true else {
            clearSourceRecovery()
            if sourceMonitoringRequested { startMonitoringSourceChanges() }
            return
        }
        guard let sourceURL = document?.sourceURL?.standardizedFileURL else {
            stopMonitoringSourceChanges()
            return
        }
        guard monitoredSourceURL != sourceURL else { return }
        clearSourceRecovery()
        if sourceMonitor?.sourceURL != sourceURL {
            startMonitoringSourceChanges()
        } else {
            monitoredSourceURL = sourceURL
        }
    }

    private func updateLocalImageMonitoring() {
        guard sourceMonitor?.isMonitoring == true, !renderedLocalImages.isEmpty else {
            localImageMonitor?.cancel()
            localImageMonitor = nil
            return
        }
        guard localImageMonitor == nil else { return }
        localImageMonitor = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1), tolerance: .milliseconds(200))
                guard !Task.isCancelled, let self else { return }
                await self.refreshLocalImagesIfChanged()
            }
        }
    }

    private func refreshLocalImagesIfChanged() async {
        guard !isPreparingDocument, !isSourceUnavailable, let snapshot = renderedSnapshot,
              renderedLocalImages.contains(where: { LocalImageFileVersion(url: $0.key) != $0.value })
        else { return }
        try? await rebuildAsync(document: snapshot.document, pageSetup: snapshot.pageSetup,
                                footers: snapshot.footers, clearsError: false)
    }

    private func scheduleSourceRecovery() {
        let now = ProcessInfo.processInfo.systemUptime
        if sourceUnavailableSince == nil { sourceUnavailableSince = now }
        let elapsed = now - (sourceUnavailableSince ?? now)
        let unavailable = elapsed >= sourceRecoveryGraceInterval
        if isSourceUnavailable != unavailable { isSourceUnavailable = unavailable }
        pendingSourceRetry?.cancel()
        let retry = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingSourceRetry = nil
            self.reloadSourceIfChanged()
        }
        pendingSourceRetry = retry
        let delay = unavailable ? 1 : min(0.25, sourceRecoveryGraceInterval - elapsed)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: retry)
    }

    private func clearSourceRecovery() {
        pendingSourceRetry?.cancel()
        pendingSourceRetry = nil
        sourceUnavailableSince = nil
        if isSourceUnavailable { isSourceUnavailable = false }
    }

    public func clearError() {
        errorMessage = nil
    }

    public func downloadRemoteImage(source: String) async {
        guard remoteImageReferences.contains(where: { $0.source == source }),
              remoteImageCache.cachedFileURL(for: source) == nil,
              !downloadingRemoteImageSources.contains(source) else {
            return
        }
        let errorRevision = manualDownloadErrorRevision
        errorMessage = nil
        downloadingRemoteImageSources.insert(source)
        defer { downloadingRemoteImageSources.remove(source) }
        do {
            _ = try await remoteImageDownloader.download(source: source)
        } catch {
            if !(error is CancellationError), !Task.isCancelled, errorRevision == nextPreparationRevision {
                errorMessage = error.localizedDescription
            }
            return
        }
        guard !Task.isCancelled else { return }
        refreshManuallyDownloadedImages([source], reportsError: errorRevision == nextPreparationRevision)
    }

    private func observeImagePreferences() {
        imagePreferenceObservation = imagePreferences?.$automaticallyDownloadRemoteImages
            .dropFirst()
            .sink { [weak self] enabled in
                // Published values arrive before the stored property changes.
                if enabled {
                    self?.scheduleAutomaticImageDownloads(enabled: true)
                } else {
                    self?.cancelAutomaticImageDownloads()
                    self?.automaticImageDocument = nil
                    self?.attemptedAutomaticImageSources.removeAll()
                }
            }
    }

    private func cancelAutomaticImageDownloads(except retainedSources: Set<String> = []) {
        let canceledSources = automaticImageTasks.keys.filter { !retainedSources.contains($0) }
        for source in canceledSources {
            automaticImageTasks.removeValue(forKey: source)?.cancel()
        }
        downloadingRemoteImageSources.subtract(canceledSources)
    }

    private func scheduleAutomaticImageDownloads(enabled: Bool? = nil) {
        guard enabled ?? imagePreferences?.automaticallyDownloadRemoteImages == true,
              let document else { return }
        if automaticImageDocument != document {
            cancelAutomaticImageDownloads(except: Set(remoteImageReferences.map(\.source)))
            attemptedAutomaticImageSources = Set(automaticImageTasks.keys)
            automaticImageDocument = document
        }
        let sources = uncachedRemoteImageSources.filter {
            RemoteImageReference.remoteURL(from: $0)?.scheme?.lowercased() == "https"
                && !downloadingRemoteImageSources.contains($0)
                && !attemptedAutomaticImageSources.contains($0)
        }
        guard !sources.isEmpty else { return }
        attemptedAutomaticImageSources.formUnion(sources)
        downloadingRemoteImageSources.formUnion(sources)
        let downloader = remoteImageDownloader
        for source in sources {
            automaticImageTasks[source] = Task { [weak self] in
                let downloaded: Bool
                do {
                    try Task.checkCancellation()
                    _ = try await downloader.download(source: source)
                    downloaded = true
                } catch {
                    downloaded = false
                }
                guard !Task.isCancelled, let self else { return }
                self.automaticImageTasks[source] = nil
                self.downloadingRemoteImageSources.remove(source)
                guard downloaded, let document = self.documentReferencingDownloadedImages([source]) else { return }
                if self.isPreparingDocument {
                    self.needsImageRefresh = true
                } else {
                    try? await self.rebuildAsync(
                        document: document,
                        pageSetup: self.activePageSetup,
                        footers: self.renderedSnapshot?.footers,
                        clearsError: false
                    )
                }
            }
        }
    }

    public func downloadAllRemoteImages() async {
        let sources = uncachedRemoteImageSources.filter {
            !downloadingRemoteImageSources.contains($0)
        }
        guard !sources.isEmpty else { return }
        let errorRevision = manualDownloadErrorRevision
        errorMessage = nil
        downloadingRemoteImageSources.formUnion(sources)
        let downloader = remoteImageDownloader
        let downloaded = await withTaskGroup(of: String?.self, returning: Set<String>.self) { group in
            for source in sources {
                group.addTask {
                    do {
                        _ = try await downloader.download(source: source)
                        return source
                    } catch {
                        return nil
                    }
                }
            }
            var downloaded = Set<String>()
            for await case let source? in group { downloaded.insert(source) }
            return downloaded
        }
        downloadingRemoteImageSources.subtract(sources)
        guard !Task.isCancelled else { return }
        let reportsError = errorRevision == nextPreparationRevision
        let failures = sources.count - downloaded.count
        if reportsError, failures > 0 {
            errorMessage = failures == 1
                ? "One remote image could not be downloaded."
                : "\(failures) remote images could not be downloaded."
        }
        refreshManuallyDownloadedImages(downloaded, reportsError: reportsError)
    }

    private var manualDownloadErrorRevision: UInt64? {
        guard !isPreparingDocument || requestedDocument == document else { return nil }
        return nextPreparationRevision
    }

    private func documentReferencingDownloadedImages(_ sources: Set<String>) -> MarkdownDocument? {
        guard !sources.isEmpty,
              let document = isPreparingDocument ? requestedDocument : document,
              RemoteImageCatalog.references(in: document).contains(where: { sources.contains($0.source) }) else { return nil }
        return document
    }

    private func refreshManuallyDownloadedImages(_ sources: Set<String>, reportsError: Bool) {
        guard let document = documentReferencingDownloadedImages(sources) else { return }
        if isPreparingDocument {
            // Let the pending request reread the cache under its own generation.
            needsImageRefresh = true
        } else {
            do {
                try renderPreview(document: document, pageSetup: activePageSetup, clearsError: false)
            } catch {
                if reportsError { errorMessage = error.localizedDescription }
            }
        }
    }

    public func report(error: Error) {
        errorMessage = error.localizedDescription
    }

    public func pdfData() throws -> Data {
        guard let renderedPDFData else { throw DocumentSessionError.noDocument }
        return renderedPDFData
    }

    public func exportData(as format: ExportFormat) throws -> Data {
        guard hasDocument else { throw DocumentSessionError.noDocument }
        switch format {
        case .pdf:
            return try pdfData()
        case .word:
            guard let renderedSnapshot else { throw DocumentSessionError.noDocument }
            return try wordExporter.wordData(
                from: renderedSnapshot.renderedText,
                pageSetup: renderedSnapshot.pageSetup,
                footers: renderedSnapshot.footers,
                decorations: renderedSnapshot.decorations
            )
        }
    }

    public func savePDF(to url: URL) throws {
        try save(to: url, as: .pdf)
    }

    public func save(to url: URL, as format: ExportFormat) throws {
        try exportData(as: format).write(to: url, options: .atomic)
    }

    public func printOperation() throws -> NSPrintOperation {
        guard let renderedPDFData else { throw DocumentSessionError.noDocument }
        return try exporter.printOperation(forPDFData: renderedPDFData)
    }

    private func observePagePreferences() {
        guard let pagePreferences else { return }
        preferenceObservation = Publishers.CombineLatest3(
            pagePreferences.$defaultPageSetup,
            pagePreferences.$leftFooter,
            pagePreferences.$rightFooter
        )
        .dropFirst()
        .sink { [weak self] defaultPageSetup, leftFooter, rightFooter in
            guard let self, let document = self.requestedDocument ?? self.document else { return }
            let hasExplicitPageSetup = self.requestedExplicitPageSetup ?? self.hasExplicitPageSetup
            let pageSetup = hasExplicitPageSetup ? self.requestedPageSetup ?? self.activePageSetup : defaultPageSetup
            let footers = ResolvedFooterConfiguration(
                leftLines: leftFooter.resolvedLines(for: document, original: self.originalSnapshot?.document),
                rightLines: rightFooter.resolvedLines(for: document, original: self.originalSnapshot?.document)
            )
            if self.hasOriginal {
                Task {
                    do { try await self.rebuildAsync(document: document, pageSetup: pageSetup) }
                    catch { self.errorMessage = error.localizedDescription }
                }
            } else {
                do { try self.rebuild(document: document, pageSetup: pageSetup, footers: footers) }
                catch { self.errorMessage = error.localizedDescription }
            }
        }
    }
}

public struct RenderedDocumentSnapshot {
    public let document: MarkdownDocument
    public let renderedText: NSAttributedString
    public let pdfData: Data
    public var sectionDestinations: [String: PDFSectionDestination] = [:]
    public let pageSetup: DocumentPageSetup
    public let footers: ResolvedFooterConfiguration
    public let revision: UInt64
    public var decorations = RevisionDecorations()
    public var reviewItems: [RevisionReviewItem] = []
    public var reviewDestinations: [String: PDFReviewDestination] = [:]
    public var baseline: OriginalDocumentSnapshot? = nil
}

private struct DocumentAttributedTextJob: @unchecked Sendable {
    let document: MarkdownDocument
    let configuration: RendererConfiguration
    let remoteImageCache: RemoteImageCache
    let original: MarkdownDocument?

    func run() -> PreparedAttributedText {
        let renderer = MarkdownRenderer(
            configuration: configuration,
            remoteImageCache: remoteImageCache
        )
        return prepareDocumentText(document, original: original, renderer: renderer)
    }
}

private func prepareDocumentText(
    _ document: MarkdownDocument, original: MarkdownDocument?, renderer: MarkdownRenderer
) -> PreparedAttributedText {
    var localImages: [URL: LocalImageFileVersion] = [:]
    renderer.willLoadLocalImage = { url in
        // Sample before reading so a file changed during rendering will be picked up on the next check.
        if localImages[url] == nil { localImages[url] = LocalImageFileVersion(url: url) }
    }
    defer { renderer.willLoadLocalImage = nil }
    let revision = renderer.render(document: document, original: original)
    return PreparedAttributedText(value: revision.text, decorations: revision.decorations,
                                  reviewItems: revision.reviewItems, localImages: localImages)
}

private struct PreparedAttributedText: @unchecked Sendable {
    let value: NSAttributedString
    let decorations: RevisionDecorations
    let reviewItems: [RevisionReviewItem]
    let localImages: [URL: LocalImageFileVersion]
}

private struct LocalImageFileVersion: Equatable {
    private let info: stat?

    init(url: URL) {
        var info = stat()
        self.info = stat(url.path, &info) == 0 ? info : nil
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        guard let left = lhs.info, let right = rhs.info else {
            return lhs.info == nil && rhs.info == nil
        }
        return left.st_dev == right.st_dev && left.st_ino == right.st_ino && left.st_size == right.st_size
            && left.st_mtimespec.tv_sec == right.st_mtimespec.tv_sec
            && left.st_mtimespec.tv_nsec == right.st_mtimespec.tv_nsec
            && left.st_ctimespec.tv_sec == right.st_ctimespec.tv_sec
            && left.st_ctimespec.tv_nsec == right.st_ctimespec.tv_nsec
    }
}

private final class SourceMonitorLifetime {
    private var monitor: SourceChangeMonitoring?

    init(monitor: SourceChangeMonitoring) {
        self.monitor = monitor
    }

    func cancel() {
        monitor = nil
    }

    deinit {
        guard let monitor else { return }
        Task { @MainActor in
            monitor.stop()
        }
    }
}

public enum DocumentSessionError: LocalizedError, Equatable {
    case noDocument

    public var errorDescription: String? {
        "Open a Markdown file before saving or printing."
    }
}

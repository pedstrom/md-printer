import XCTest
import UIKit
import MarkdownPrinterCore
@testable import MarkdownPrinterMobileSupport

@MainActor
final class MobileDocumentSessionTests: XCTestCase {
    private enum TestError: LocalizedError {
        case failed
        var errorDescription: String? { "Test export failed." }
    }

    func testInitialDocumentBuildsPresentationAndRevision() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Session.md")
        try Data("# Session\n\nBody".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let session = MobileDocumentSession(document: try MarkdownDocument.load(from: url), sourceURL: url)

        XCTAssertEqual(session.title, "Session")
        XCTAssertEqual(session.presentation?.blocks.count, 2)
        XCTAssertEqual(session.sourceURL, url)
        XCTAssertEqual(session.revision, 1)
        XCTAssertEqual(session.documentRevision, 1)
        XCTAssertEqual(session.pdfState, .idle)
    }

    func testPDFDataCachesByRevisionAndSharesAnInFlightTask() async throws {
        var calls = 0
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Cache", markdown: "First"),
            pdfProvider: { document in
                calls += 1
                try await Task.sleep(for: .milliseconds(25))
                return Data("PDF:\(document.markdown)".utf8)
            }
        )

        async let first = session.pdfData()
        async let second = session.pdfData()
        let values = try await [first, second]
        XCTAssertEqual(values[0], values[1])
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(session.pdfState, .ready)
        let cached = try await session.pdfData()
        XCTAssertEqual(cached, values[0])
        XCTAssertEqual(calls, 1)

        session.apply(MarkdownDocument(title: "Cache", markdown: "Second"))
        XCTAssertEqual(session.pdfState, .idle)
        let regenerated = try await session.pdfData()
        XCTAssertEqual(regenerated, Data("PDF:Second".utf8))
        XCTAssertEqual(calls, 2)
    }

    func testPDFFailureAndClearErrorAreRecoverable() async {
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Failure", markdown: "Body"),
            pdfProvider: { _ in throw TestError.failed }
        )
        do {
            _ = try await session.pdfData()
            XCTFail("Expected failure")
        } catch {
            XCTAssertEqual(error.localizedDescription, "Test export failed.")
        }
        XCTAssertEqual(session.pdfState, .failed("Test export failed."))
        XCTAssertEqual(session.errorMessage, "Test export failed.")
        session.clearError()
        XCTAssertNil(session.errorMessage)
    }

    func testNoDocumentAndCancellationStates() async {
        let empty = MobileDocumentSession(pdfProvider: { _ in Data() })
        XCTAssertEqual(empty.title, "Markdown Printer")
        do {
            _ = try await empty.pdfData()
            XCTFail("Expected no document")
        } catch {
            XCTAssertEqual(error as? MobileDocumentSessionError, .noDocument)
        }
        XCTAssertNotNil(MobileDocumentSessionError.noDocument.errorDescription)

        let cancellable = MobileDocumentSession(
            document: MarkdownDocument(title: "Cancel", markdown: "Body"),
            pdfProvider: { _ in
                try await Task.sleep(for: .seconds(10))
                return Data()
            }
        )
        let task = Task { try await cancellable.pdfData() }
        await Task.yield()
        XCTAssertEqual(cancellable.pdfState, .preparing)
        cancellable.cancelPDFGeneration()
        do {
            _ = try await task.value
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
        XCTAssertEqual(cancellable.pdfState, .idle)
    }

    func testLoadAndRefresh() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobileSessionTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let originalURL = directory.appendingPathComponent("Original.md")
        try Data("# Original".utf8).write(to: originalURL)

        let session = MobileDocumentSession()
        await session.load(url: originalURL)
        XCTAssertEqual(session.title, "Original")
        let firstRevision = session.revision

        try Data("# Updated".utf8).write(to: originalURL, options: .atomic)
        try FileManager.default.setAttributes(
            [.modificationDate: Date().addingTimeInterval(2)],
            ofItemAtPath: originalURL.path
        )
        await session.refreshIfChanged()
        XCTAssertEqual(session.title, "Updated")
        XCTAssertGreaterThan(session.revision, firstRevision)
    }

    func testLoadWithEscapedFragmentPreservesFileIdentityAndQueuesHeading() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Section-\(UUID()).md")
        try Data("# Café\n\nBody".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        var components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        components.percentEncodedFragment = "caf%C3%A9"
        let session = MobileDocumentSession()

        await session.load(url: try XCTUnwrap(components.url))

        XCTAssertEqual(session.sourceURL, url.standardizedFileURL)
        XCTAssertEqual(session.presentation?.sectionCatalog.sections.first?.anchor, "café")
        let request = try XCTUnwrap(MobileSectionNavigation.shared.request(for: url))
        XCTAssertEqual(request.fragment, "café")
        MobileSectionNavigation.shared.complete(request)
        XCTAssertNil(MobileSectionNavigation.shared.request(for: url))
    }

    func testLoadFailurePublishesReadableError() async {
        let session = MobileDocumentSession()
        await session.refreshIfChanged()
        await session.load(
            url: FileManager.default.temporaryDirectory.appendingPathComponent("definitely-missing.md")
        )
        XCTAssertNil(session.document)
        XCTAssertNotNil(session.errorMessage)
    }

    func testPermissionFailurePublishesARecoverableFileRequest() async {
        let deniedLoader = MobileDocumentLoader { _ in
            throw CocoaError(.fileReadNoPermission)
        }
        let session = MobileDocumentSession(
            loader: deniedLoader,
            pdfProvider: { _ in Data() }
        )
        let requestedURL = URL(fileURLWithPath: "/provider/research-integration-map.md")

        await session.load(url: requestedURL)

        XCTAssertNil(session.document)
        XCTAssertEqual(
            session.permissionRequest,
            MobileDocumentPermissionRequest(url: requestedURL)
        )
        XCTAssertEqual(
            session.errorMessage,
            "Allow access to the folder containing “research-integration-map.md” so Markdown Printer can open it."
        )
    }

    func testPermissionRequestCanAuthorizeContainingDirectoryOnce() async throws {
        let suiteName = "MobileDocumentSessionTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = MobileDirectoryAccessStore(
            defaults: defaults,
            bookmarkKey: "authorized-folders",
            bookmarkCreator: { _ in Data("bookmark".utf8) },
            bookmarkResolver: { _ in throw CocoaError(.fileReadUnknown) },
            leaseFactory: { url in
                SecurityScopedResourceLease(
                    url: url,
                    startAccessing: { true },
                    stopAccessing: {}
                )
            },
            isReadableDirectory: { _ in false }
        )
        let deniedLoader = MobileDocumentLoader { _ in
            throw CocoaError(.fileReadNoPermission)
        }
        let session = MobileDocumentSession(
            loader: deniedLoader,
            directoryAccessStore: store,
            pdfProvider: { _ in Data() }
        )
        let requestedURL = URL(fileURLWithPath: "/provider/project/research.md")

        XCTAssertThrowsError(try session.authorizeDirectory(URL(fileURLWithPath: "/provider"))) { error in
            XCTAssertEqual(error as? MobileDirectoryAccessError, .noPendingRequest)
        }
        await session.load(url: requestedURL)
        XCTAssertThrowsError(
            try session.authorizeDirectory(URL(fileURLWithPath: "/provider/elsewhere"))
        ) { error in
            XCTAssertEqual(error as? MobileDirectoryAccessError, .wrongFolder("research.md"))
        }

        try session.authorizeDirectory(URL(fileURLWithPath: "/provider/project", isDirectory: true))
        XCTAssertTrue(store.hasAccess(to: requestedURL))
        XCTAssertEqual(defaults.array(forKey: "authorized-folders") as? [Data], [Data("bookmark".utf8)])
    }

    func testDefaultExporterProducesAndCachesARealPDF() async throws {
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Default Export", markdown: "# Default Export\n\nBody")
        )
        let first = try await session.pdfData()
        let second = try await session.pdfData()
        XCTAssertFalse(first.isEmpty)
        XCTAssertEqual(first, second)
        XCTAssertEqual(session.pdfState, .ready)
    }

    func testRemoteImageDownloadsInvalidatePDFAndDownloadOnlyUncachedSources() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobileRemoteImages-\(UUID().uuidString)", isDirectory: true)
        let cache = RemoteImageCache(directoryURL: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let imageData = try makePNG()
        let downloader = MobileTestRemoteImageDownloader(cache: cache, imageData: imageData)
        var pdfCalls = 0
        let first = "https://example.com/one.png"
        let second = "https://example.com/two.png"
        let session = MobileDocumentSession(
            document: MarkdownDocument(
                title: "Remote",
                markdown: "![One](\(first))\n\n<img src='\(second)' alt='Two'>"
            ),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in
                pdfCalls += 1
                return Data("PDF-\(pdfCalls)".utf8)
            }
        )
        _ = try await session.pdfData()
        let initialRevision = session.revision
        let initialDocumentRevision = session.documentRevision
        XCTAssertEqual(session.uncachedRemoteImageSources, [first, second])

        await session.downloadRemoteImage(source: "https://example.com/not-present.png")
        let requestsBeforeDownload = await downloader.requestedSources()
        XCTAssertEqual(requestsBeforeDownload, [])
        await session.downloadRemoteImage(source: first)
        XCTAssertGreaterThan(session.revision, initialRevision)
        XCTAssertEqual(session.documentRevision, initialDocumentRevision)
        XCTAssertEqual(session.remoteImageRevision, 1)
        XCTAssertEqual(session.pdfState, .idle)
        XCTAssertNotNil(cache.cachedFileURL(for: first))

        _ = try await session.pdfData()
        XCTAssertEqual(pdfCalls, 2)
        await session.downloadRemoteImage(source: first)
        await session.downloadAllRemoteImages()
        let requestedSources = await downloader.requestedSources()
        XCTAssertEqual(requestedSources, [first, second])
        XCTAssertTrue(session.uncachedRemoteImageSources.isEmpty)
        XCTAssertEqual(session.remoteImageRevision, 2)
        XCTAssertTrue(session.downloadingRemoteImageSources.isEmpty)
        XCTAssertNil(session.errorMessage)
    }

    func testRemoteImageFailuresAreReportedWithoutDiscardingSuccessfulDownloads() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobileRemoteImageFailures-\(UUID().uuidString)", isDirectory: true)
        let cache = RemoteImageCache(directoryURL: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = "https://example.com/fail-one.png"
        let second = "https://example.com/fail-two.png"
        let downloader = MobileTestRemoteImageDownloader(
            cache: cache,
            imageData: try makePNG(),
            failingSources: [first, second]
        )
        let session = MobileDocumentSession(
            document: MarkdownDocument(
                title: "Remote",
                markdown: "![One](\(first))\n\n![Two](\(second))"
            ),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in Data() }
        )

        await session.loadRemoteImagesIfAvailable()
        XCTAssertNil(session.errorMessage)
        let automaticRequests = await downloader.requestedSources()
        XCTAssertEqual(automaticRequests.sorted(), [first, second].sorted())

        await session.downloadRemoteImage(source: first)
        XCTAssertEqual(session.errorMessage, "Test remote image failure.")
        await session.downloadAllRemoteImages()
        XCTAssertEqual(session.errorMessage, "2 remote images could not be downloaded.")
        XCTAssertEqual(session.remoteImageRevision, 0)
        XCTAssertTrue(session.downloadingRemoteImageSources.isEmpty)
    }

    func testTransientSourceLossKeepsPresentationAndRetriesWithoutAlert() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = directory.appendingPathComponent("sample.md")
        try Data("# Original".utf8).write(to: source)
        let session = MobileDocumentSession()
        await session.load(url: source)
        let initialRevision = session.documentRevision

        try FileManager.default.removeItem(at: source)
        await session.refreshIfChanged()
        XCTAssertTrue(session.sourceTemporarilyUnavailable)
        XCTAssertEqual(session.title, "Original")
        XCTAssertEqual(session.documentRevision, initialRevision)
        XCTAssertNil(session.errorMessage)
        XCTAssertNil(session.permissionRequest)

        try Data("# Recovered".utf8).write(to: source, options: .atomic)
        await session.refreshIfChanged()
        XCTAssertFalse(session.sourceTemporarilyUnavailable)
        XCTAssertEqual(session.title, "Recovered")
        XCTAssertEqual(session.documentRevision, initialRevision + 1)
    }

    func testNestedLocalImageAppearanceReplacementAndRemovalInvalidatePDFWithoutReload() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = directory.appendingPathComponent("sample.md")
        let image = directory.appendingPathComponent("pictures/sample image.png")
        try Data("""
            # Image fixture

            | Image | Label |
            | --- | --- |
            | ![Example](pictures/sample%20image.png) | Example |
            """.utf8).write(to: source)
        let png = try makePNG()
        var pdfCalls = 0
        let session = MobileDocumentSession(pdfProvider: { _ in
            pdfCalls += 1
            return Data("PDF \(pdfCalls)".utf8)
        })
        await session.load(url: source)
        let documentRevision = session.documentRevision
        _ = try await session.pdfData()

        try FileManager.default.createDirectory(at: image.deletingLastPathComponent(), withIntermediateDirectories: true)
        try png.write(to: image)
        await session.refreshIfChanged()
        XCTAssertEqual(session.remoteImageRevision, 1)
        XCTAssertEqual(session.documentRevision, documentRevision)
        XCTAssertEqual(session.pdfState, .idle)
        _ = try await session.pdfData()
        XCTAssertEqual(pdfCalls, 2)

        try png.write(to: image, options: .atomic)
        await session.refreshIfChanged()
        XCTAssertEqual(session.remoteImageRevision, 2)
        try FileManager.default.removeItem(at: image)
        await session.refreshIfChanged()
        XCTAssertEqual(session.remoteImageRevision, 3)
        await session.refreshIfChanged()
        XCTAssertEqual(session.remoteImageRevision, 3)
        XCTAssertEqual(session.documentRevision, documentRevision)
    }

    func testRemoteImagesRefreshIndividuallyAndRetainRelevantInFlightWork() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RemoteImageCache(directoryURL: directory)
        let downloader = ControlledMobileImageDownloader(cache: cache, imageData: try makePNG())
        let fast = "https://example.com/fast.png"
        let retained = "https://example.com/retained.png"
        let removed = "https://example.com/removed.png"
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Original", markdown: "![Fast](\(fast))\n\n![Keep](\(retained))\n\n![Remove](\(removed))"),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in Data() }
        )
        let first = Task { await session.downloadAllRemoteImages() }
        try await waitFor { await downloader.requestCount == 3 }
        await downloader.complete(fast)
        try await waitFor { session.remoteImageRevision == 1 }
        XCTAssertEqual(session.downloadingRemoteImageSources, [retained, removed])

        session.apply(MarkdownDocument(title: "Updated", markdown: "![Keep](\(retained))"))
        XCTAssertEqual(session.downloadingRemoteImageSources, [retained])
        let current = Task { await session.loadRemoteImagesIfAvailable() }
        await downloader.complete(removed, fail: true)
        await downloader.complete(retained)
        await current.value
        await first.value
        XCTAssertEqual(session.remoteImageRevision, 2)
        XCTAssertTrue(session.downloadingRemoteImageSources.isEmpty)
        XCTAssertNil(session.errorMessage)
        let requests = await downloader.requestCount
        XCTAssertEqual(requests, 3)
    }

    func testTurningAutomaticDownloadsOffKeepsManualRetryAvailable() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RemoteImageCache(directoryURL: directory)
        let downloader = ControlledMobileImageDownloader(cache: cache, imageData: try makePNG())
        let automatic = "https://example.com/automatic.png"
        let manual = "https://example.com/manual.png"
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Images", markdown: "![Auto](\(automatic))\n\n![Manual](\(manual))"),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in Data() }
        )

        await session.loadRemoteImagesIfAvailable(automaticallyDownload: false)
        let initialRequests = await downloader.requestCount
        XCTAssertEqual(initialRequests, 0)
        let explicit = Task { await session.downloadRemoteImage(source: manual) }
        try await waitFor { await downloader.requestCount == 1 }
        let auto = Task { await session.loadRemoteImagesIfAvailable() }
        try await waitFor { await downloader.requestCount == 2 }
        await session.loadRemoteImagesIfAvailable(automaticallyDownload: false)
        XCTAssertEqual(session.downloadingRemoteImageSources, [manual])
        await downloader.complete(automatic, fail: true)
        await downloader.complete(manual)
        await auto.value
        await explicit.value
        XCTAssertNotNil(cache.cachedFileURL(for: manual))
        XCTAssertEqual(session.remoteImageRevision, 1)
        XCTAssertNil(session.errorMessage)
    }

    func testPendingPDFRequestRetriesAfterSuccessiveImagesArrive() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RemoteImageCache(directoryURL: directory)
        let downloader = ControlledMobileImageDownloader(cache: cache, imageData: try makePNG())
        let one = "https://example.com/one.png"
        let two = "https://example.com/two.png"
        var calls = 0
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Example", markdown: "![One](\(one))\n\n![Two](\(two))"),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in
                calls += 1
                if calls < 3 { try await Task.sleep(for: .seconds(30)) }
                return Data("Updated PDF".utf8)
            }
        )
        let waiting = Task { try await session.pdfData() }
        try await waitFor { calls == 1 }
        let images = Task { await session.loadRemoteImagesIfAvailable() }
        try await waitFor { await downloader.requestCount == 2 }
        await downloader.complete(one)
        try await waitFor { calls == 2 }
        await downloader.complete(two)
        await images.value
        let result = try await waiting.value
        XCTAssertEqual(result, Data("Updated PDF".utf8))
        XCTAssertEqual(calls, 3)
        XCTAssertEqual(session.pdfState, .ready)
    }

    func testRemovedThenReintroducedImageDoesNotAcceptStaleDownloadResult() async throws {
        let directory = try makeFixtureDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RemoteImageCache(directoryURL: directory)
        let downloader = ControlledMobileImageDownloader(cache: cache, imageData: try makePNG())
        let source = "https://example.com/sample.png"
        let markdown = "![Sample](\(source))"
        let session = MobileDocumentSession(
            document: MarkdownDocument(title: "Original", markdown: markdown),
            remoteImageCache: cache,
            remoteImageDownloader: downloader,
            pdfProvider: { _ in Data() }
        )
        let old = Task { await session.downloadRemoteImage(source: source) }
        try await waitFor { await downloader.requestCount == 1 }
        session.apply(MarkdownDocument(title: "Other", markdown: "Other text"))
        session.apply(MarkdownDocument(title: "Current", markdown: markdown))
        let current = Task { await session.downloadRemoteImage(source: source) }
        try await waitFor { await downloader.requestCount == 2 }

        await downloader.complete(source, fail: true)
        await old.value
        XCTAssertEqual(session.downloadingRemoteImageSources, [source])
        XCTAssertEqual(session.remoteImageRevision, 0)
        XCTAssertNil(session.errorMessage)

        await downloader.complete(source)
        await current.value
        XCTAssertTrue(session.downloadingRemoteImageSources.isEmpty)
        XCTAssertEqual(session.remoteImageRevision, 1)
        XCTAssertNil(session.errorMessage)
    }

    private func makeFixtureDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobileOpenFiles-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func waitFor(_ condition: @MainActor () async -> Bool) async throws {
        for _ in 0..<200 {
            if await condition() { return }
            try await Task.sleep(for: .milliseconds(5))
        }
        throw TestError.failed
    }

    private func makePNG() throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 18, height: 12)).image { context in
            UIColor.systemPink.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 18, height: 12))
        }
        return try XCTUnwrap(image.pngData())
    }
}

private enum MobileRemoteImageTestError: LocalizedError {
    case failed

    var errorDescription: String? { "Test remote image failure." }
}

private actor ControlledMobileImageDownloader: RemoteImageDownloading {
    let cache: RemoteImageCache
    let imageData: Data
    private var waiters: [String: [CheckedContinuation<Bool, Never>]] = [:]
    private(set) var requestCount = 0

    init(cache: RemoteImageCache, imageData: Data) {
        self.cache = cache
        self.imageData = imageData
    }

    func download(source: String) async throws -> URL {
        requestCount += 1
        let fail = await withCheckedContinuation { waiters[source, default: []].append($0) }
        if fail { throw MobileRemoteImageTestError.failed }
        try Task.checkCancellation()
        return try cache.store(imageData, for: source)
    }

    func complete(_ source: String, fail: Bool = false) {
        guard let waiter = waiters[source]?.first else { return }
        waiters[source]?.removeFirst()
        waiter.resume(returning: fail)
    }
}

private actor MobileTestRemoteImageDownloader: RemoteImageDownloading {
    let cache: RemoteImageCache
    let imageData: Data
    let failingSources: Set<String>
    private var sources: [String] = []

    init(
        cache: RemoteImageCache,
        imageData: Data,
        failingSources: Set<String> = []
    ) {
        self.cache = cache
        self.imageData = imageData
        self.failingSources = failingSources
    }

    func download(source: String) async throws -> URL {
        sources.append(source)
        if failingSources.contains(source) { throw MobileRemoteImageTestError.failed }
        return try cache.store(imageData, for: source)
    }

    func requestedSources() -> [String] {
        sources
    }
}

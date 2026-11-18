import AppKit
import XCTest
@testable import MarkdownPrinterUI

@MainActor
final class StableWindowTitleViewTests: XCTestCase {
    func testNativeTitleNotificationsDoNotSynchronouslyRewriteTheTitle() {
        let (window, host) = makeWindow()
        host.updateTitle("A Synthetic Heading")
        drainTitleUpdates()
        XCTAssertEqual(window.title, "A Synthetic Heading")

        var observedTitles: [String] = []
        let observation = window.observe(\.title, options: [.new]) { window, _ in
            observedTitles.append(window.title)
        }
        defer { observation.invalidate() }
        window.title = "sample.md"

        XCTAssertEqual(window.title, "sample.md")
        XCTAssertEqual(observedTitles, ["sample.md"])
        drainTitleUpdates()
        XCTAssertEqual(window.title, "A Synthetic Heading")
        XCTAssertEqual(observedTitles, ["sample.md", "A Synthetic Heading"])
    }

    func testTitleChangesWaitForMenuTrackingAndUseTheLatestHeading() {
        let (window, host) = makeWindow()
        host.updateTitle("Initial Heading")
        drainTitleUpdates()
        let url = URL(fileURLWithPath: "/tmp/title-menu-example.md")
        window.representedURL = url

        window.title = "title-menu-example.md"
        host.updateTitle("Intermediate Heading")
        host.updateTitle("Latest Heading")
        for _ in 0..<3 {
            RunLoop.main.run(mode: .eventTracking, before: Date(timeIntervalSinceNow: 0.01))
        }

        XCTAssertEqual(window.title, "title-menu-example.md")
        XCTAssertEqual(window.representedURL, url)
        drainTitleUpdates()
        XCTAssertEqual(window.title, "Latest Heading")
        XCTAssertEqual(window.representedURL, url)
    }

    func testQueuedUpdateFollowsWindowAttachmentAndStopsObservingOldWindow() {
        let (first, host) = makeWindow()
        host.updateTitle("Attached Heading")
        let second = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        second.contentView = host
        drainTitleUpdates()

        XCTAssertEqual(second.title, "Attached Heading")
        XCTAssertEqual(first.title, "")
        first.title = "Old Window"
        drainTitleUpdates()
        XCTAssertEqual(first.title, "Old Window")

        second.title = "Temporary Title"
        host.removeFromSuperview()
        drainTitleUpdates()
        XCTAssertEqual(second.title, "Temporary Title")
    }

    func testRedundantAndEmptyUpdatesLeaveTheNativeTitleAlone() {
        let (window, host) = makeWindow()
        host.updateTitle("Stable Heading")
        drainTitleUpdates()
        var writeCount = 0
        let observation = window.observe(\.title) { _, _ in writeCount += 1 }
        defer { observation.invalidate() }

        host.updateTitle("Stable Heading")
        host.viewDidMoveToWindow()
        host.updateTitle("")
        drainTitleUpdates()
        XCTAssertEqual(window.title, "Stable Heading")
        XCTAssertEqual(writeCount, 0)
    }

    func testQueuedUpdateDoesNotRetainTheHost() {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        weak var releasedHost: StableWindowTitleHostView?
        autoreleasepool {
            let host = StableWindowTitleHostView(frame: .zero)
            releasedHost = host
            window.contentView = host
            host.updateTitle("Discarded Heading")
            window.contentView = nil
        }
        XCTAssertNil(releasedHost)
        drainTitleUpdates()
        XCTAssertEqual(window.title, "")
    }

    func testHostAcceptsTitleUpdatesBeforeJoiningAWindow() {
        let host = StableWindowTitleHostView(frame: .zero)

        host.updateTitle("Markdown Heading")
        host.viewDidMoveToWindow()

        XCTAssertNil(host.window)
    }

    func testPolicyRestoresTheDocumentTitleWithoutRedundantWrites() {
        let window = TestWindowTitle(title: "notes.md")

        XCTAssertTrue(StableWindowTitlePolicy.enforce("Markdown Heading", on: window))
        XCTAssertEqual(window.title, "Markdown Heading")
        XCTAssertEqual(window.setCount, 1)

        XCTAssertFalse(StableWindowTitlePolicy.enforce("Markdown Heading", on: window))
        XCTAssertEqual(window.setCount, 1)

        window.title = "notes.md"
        XCTAssertTrue(StableWindowTitlePolicy.enforce("Markdown Heading", on: window))
        XCTAssertEqual(window.title, "Markdown Heading")
        XCTAssertEqual(window.setCount, 3)

        XCTAssertFalse(StableWindowTitlePolicy.enforce("", on: window))
        XCTAssertEqual(window.setCount, 3)
    }

    private func makeWindow() -> (NSWindow, StableWindowTitleHostView) {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        let host = StableWindowTitleHostView(frame: .zero)
        window.contentView = host
        return (window, host)
    }

    private func drainTitleUpdates() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
    }
}

@MainActor
private final class TestWindowTitle: WindowTitleWriting {
    var title: String {
        didSet { setCount += 1 }
    }
    private(set) var setCount = 0

    init(title: String) {
        self.title = title
    }
}

import AppKit
import XCTest
@testable import MarkdownPrinterUI

@MainActor
final class ApplicationLifecycleDelegateTests: XCTestCase {
    func testInitializationExpandsRecentDocumentsToTwenty() throws {
        let suiteName = "ApplicationLifecycleDelegateTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(10, forKey: "NSRecentDocumentsLimit")
        defaults.set("preserved", forKey: "unrelatedPreference")

        _ = ApplicationLifecycleDelegate(defaults: defaults)

        XCTAssertEqual(defaults.integer(forKey: "NSRecentDocumentsLimit"), 20)
        XCTAssertEqual(defaults.string(forKey: "unrelatedPreference"), "preserved")
    }

    func testNativeDocumentControllerUsesTwentyRecentDocumentsAfterInitialization() {
        _ = ApplicationLifecycleDelegate()

        XCTAssertEqual(NSDocumentController().maximumRecentDocumentCount, 20)
    }

    func testApplicationTerminatesAfterLastWindowCloses() {
        let delegate = ApplicationLifecycleDelegate()

        XCTAssertTrue(delegate.applicationShouldTerminateAfterLastWindowClosed(.shared))
    }

    func testNormalTerminationCapturesWorkspaceBeforeTerminating() {
        let delegate = ApplicationLifecycleDelegate()
        var captureCount = 0
        delegate.normalTerminationHandler = { captureCount += 1 }

        let reply = delegate.applicationShouldTerminate(.shared)

        XCTAssertEqual(reply, .terminateNow)
        XCTAssertEqual(captureCount, 1)
    }

    func testNewWindowForTabUsesTheInstalledHandler() {
        let delegate = ApplicationLifecycleDelegate()
        var invocationCount = 0
        delegate.newTabHandler = {
            invocationCount += 1
        }

        delegate.newWindowForTab(nil)

        XCTAssertEqual(invocationCount, 1)
    }

    func testGeneratedHelpIsReplacedByReusableHelpAndReleaseNotesActions() throws {
        let delegate = ApplicationLifecycleDelegate()
        var destinations: [MarkdownPrinterHelpDestination] = []
        delegate.helpHandler = { destinations.append($0) }
        var openedURLs: [URL] = []
        delegate.externalURLOpener = { openedURLs.append($0) }
        let mainMenu = NSMenu()
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        let helpMenu = NSMenu(title: "Help")
        let unrelated = NSMenuItem(title: "Support", action: nil, keyEquivalent: "")
        helpMenu.addItem(unrelated)
        helpMenu.addItem(
            withTitle: "Markdown Printer Help",
            action: #selector(NSApplication.showHelp(_:)),
            keyEquivalent: ""
        )
        helpItem.submenu = helpMenu
        mainMenu.addItem(helpItem)

        delegate.configureHelpMenu(in: mainMenu)
        let configuredItems = helpMenu.items
        delegate.configureHelpMenu(in: mainMenu)
        helpMenu.update()

        XCTAssertEqual(helpMenu.items, configuredItems)
        XCTAssertEqual(
            helpMenu.items.map(\.title),
            ["Support", "Markdown Printer Help", "Keyboard Shortcuts", "Release Notes"]
        )
        let overview = try XCTUnwrap(helpMenu.item(withTitle: "Markdown Printer Help"))
        let shortcuts = try XCTUnwrap(helpMenu.item(withTitle: "Keyboard Shortcuts"))
        let releaseNotes = try XCTUnwrap(helpMenu.item(withTitle: "Release Notes"))
        XCTAssertTrue(overview.target === delegate)
        XCTAssertTrue(shortcuts.target === delegate)
        XCTAssertTrue(releaseNotes.target === delegate)
        XCTAssertTrue(releaseNotes.isEnabled)
        XCTAssertEqual(releaseNotes.keyEquivalent, "")
        _ = overview.target?.perform(overview.action, with: overview)
        _ = shortcuts.target?.perform(shortcuts.action, with: shortcuts)
        _ = releaseNotes.target?.perform(releaseNotes.action, with: releaseNotes)
        XCTAssertEqual(destinations, [.overview, .shortcuts])
        XCTAssertEqual(
            openedURLs.map(\.absoluteString),
            ["https://github.com/pedstrom/md-printer/releases"]
        )

        helpMenu.removeAllItems()
        helpMenu.addItem(
            withTitle: "Markdown Printer Help",
            action: #selector(NSApplication.showHelp(_:)),
            keyEquivalent: ""
        )
        try XCTUnwrap(helpMenu.delegate).menuWillOpen?(helpMenu)
        XCTAssertEqual(
            helpMenu.items.map(\.title),
            ["Markdown Printer Help", "Keyboard Shortcuts", "Release Notes"]
        )
    }

    func testCloseCommandRoutesCommandWToTheFocusedClosableWindow() throws {
        let delegate = ApplicationLifecycleDelegate()
        let window = CloseTrackingWindow(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
            styleMask: [.closable],
            backing: .buffered,
            defer: false
        )
        delegate.focusedWindowProvider = { window }
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        let recent = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        recent.submenu = NSMenu(title: "Open Recent")
        fileMenu.addItem(recent)
        fileMenu.addItem(withTitle: "Close", action: nil, keyEquivalent: "w")
        fileMenu.addItem(withTitle: "Close", action: nil, keyEquivalent: "w")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.configureFileMenu(in: mainMenu)
        delegate.configureFileMenu(in: mainMenu)

        let closeItems = fileMenu.items.filter { $0.title == "Close" }
        let close = try XCTUnwrap(closeItems.first)
        let reopen = try XCTUnwrap(
            fileMenu.item(withTitle: "Reopen Windows from Last Session")
        )
        XCTAssertEqual(closeItems.count, 1)
        XCTAssertEqual(fileMenu.index(of: close), fileMenu.index(of: reopen) + 1)
        XCTAssertEqual(close.identifier?.rawValue, "com.peteedstrom.markdown-printer.close-window")
        XCTAssertTrue(close.target === delegate)
        XCTAssertEqual(close.action, #selector(ApplicationLifecycleDelegate.closeFocusedWindow(_:)))
        XCTAssertEqual(close.keyEquivalent, "w")
        XCTAssertEqual(close.keyEquivalentModifierMask, .command)
        XCTAssertTrue(close.isEnabled)

        _ = close.target?.perform(close.action, with: close)
        XCTAssertEqual(window.performCloseCount, 1)

        delegate.focusedWindowProvider = { nil }
        delegate.configureFileMenu(in: mainMenu)
        XCTAssertFalse(close.isEnabled)
        delegate.closeFocusedWindow(nil)
        XCTAssertEqual(window.performCloseCount, 1)
    }

    func testGeneratedNewDocumentSubmenuIsHiddenWithoutChangingOtherFileItems() throws {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        let newItem = NSMenuItem(title: "New", action: nil, keyEquivalent: "")
        let newMenu = NSMenu(title: "New")
        newMenu.addItem(withTitle: "New Markdown Printer Window", action: nil, keyEquivalent: "n")
        newMenu.addItem(withTitle: "New Document", action: nil, keyEquivalent: "")
        newItem.submenu = newMenu
        fileMenu.addItem(withTitle: "New Window", action: nil, keyEquivalent: "n")
        fileMenu.addItem(withTitle: "New Tab", action: nil, keyEquivalent: "t")
        fileMenu.addItem(newItem)
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.hideGeneratedNewSubmenu(in: mainMenu)

        XCTAssertEqual(fileMenu.items.map(\.title), ["New Window", "New Tab", "New", "Open…"])
        XCTAssertTrue(newItem.isHidden)
        XCTAssertFalse(fileMenu.item(withTitle: "New Window")?.isHidden == true)
        XCTAssertFalse(fileMenu.item(withTitle: "Open…")?.isHidden == true)
    }

    func testGeneratedSaveDuplicateAndShareMenuAreRemovedWithoutChangingOtherFileItems() {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        let duplicate = NSMenuItem(title: "Duplicate", action: nil, keyEquivalent: "")
        let genericShare = NSMenuItem(title: "Share", action: nil, keyEquivalent: "")
        genericShare.submenu = NSMenu(title: "Share")
        let save = NSMenuItem(title: "Save", action: nil, keyEquivalent: "s")
        let saveAs = NSMenuItem(title: "Save As…", action: nil, keyEquivalent: "s")
        let preferredShare = NSMenuItem(title: "Share PDF…", action: nil, keyEquivalent: "")
        let open = NSMenuItem(title: "Open…", action: nil, keyEquivalent: "o")
        fileMenu.addItem(open)
        fileMenu.addItem(duplicate)
        fileMenu.addItem(genericShare)
        fileMenu.addItem(save)
        fileMenu.addItem(saveAs)
        fileMenu.addItem(preferredShare)
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.hideGeneratedFileItems(in: mainMenu)

        XCTAssertFalse(fileMenu.items.contains(duplicate))
        XCTAssertFalse(fileMenu.items.contains(genericShare))
        XCTAssertFalse(fileMenu.items.contains(save))
        XCTAssertFalse(open.isHidden)
        XCTAssertTrue(fileMenu.items.contains(saveAs))
        XCTAssertTrue(fileMenu.items.contains(preferredShare))
    }

    func testEditCleanupPreservesTextFieldCommandsAndNormalizesSeparators() {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let editItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: nil, keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo Typing", action: nil, keyEquivalent: "z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: nil, keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: nil, keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: nil, keyEquivalent: "v")
        editMenu.addItem(withTitle: "Delete", action: nil, keyEquivalent: "")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Writing Tools", action: nil, keyEquivalent: "")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Select All", action: nil, keyEquivalent: "a")
        let find = NSMenuItem(title: "Find", action: nil, keyEquivalent: "")
        find.submenu = NSMenu(title: "Find")
        editMenu.addItem(find)
        editMenu.addItem(withTitle: "Emoji & Symbols", action: nil, keyEquivalent: "")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        delegate.hideIrrelevantReadOnlyEditItems(in: mainMenu)

        XCTAssertEqual(
            editMenu.items.filter { !$0.isSeparatorItem }.map(\.title),
            ["Undo", "Redo Typing", "Cut", "Copy", "Paste", "Delete", "Select All", "Find"]
        )
        XCTAssertFalse(editMenu.items.first?.isSeparatorItem == true)
        XCTAssertFalse(editMenu.items.last?.isSeparatorItem == true)
        XCTAssertFalse(zip(editMenu.items, editMenu.items.dropFirst()).contains { pair in
            pair.0.isSeparatorItem && pair.1.isSeparatorItem
        })

        delegate.configureFileMenu(in: mainMenu)
        editMenu.addItem(withTitle: "Writing Tools", action: nil, keyEquivalent: "")
        editMenu.delegate?.menuWillOpen?(editMenu)

        XCTAssertNil(editMenu.item(withTitle: "Writing Tools"))
    }

    func testEditMenuProxyForwardsSwiftUIUpdatesBeforeCleaningRepopulatedItems() throws {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let editItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Copy", action: nil, keyEquivalent: "c")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)
        let originalDelegate = TestMenuDelegate()
        editMenu.delegate = originalDelegate

        delegate.configureFileMenu(in: mainMenu)
        let proxy = try XCTUnwrap(editMenu.delegate)

        editMenu.addItem(withTitle: "Writing Tools", action: nil, keyEquivalent: "")
        proxy.menuNeedsUpdate?(editMenu)
        XCTAssertEqual(originalDelegate.needsUpdateCount, 1)
        XCTAssertNil(editMenu.item(withTitle: "Writing Tools"))

        editMenu.addItem(withTitle: "AutoFill", action: nil, keyEquivalent: "")
        proxy.menuWillOpen?(editMenu)
        XCTAssertEqual(originalDelegate.willOpenCount, 1)
        XCTAssertNil(editMenu.item(withTitle: "AutoFill"))
    }

    func testDuplicateWindowCommandsPreserveGeneratedSlotsAndTheNativeRecentSubmenu() throws {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "New Window", action: nil, keyEquivalent: "n")
        fileMenu.addItem(withTitle: "New Tab", action: nil, keyEquivalent: "t")
        fileMenu.addItem(withTitle: "New Window", action: nil, keyEquivalent: "n")
        fileMenu.addItem(withTitle: "New Tab", action: nil, keyEquivalent: "t")
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        let recent = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        let recentMenu = NSMenu(title: "Open Recent")
        recentMenu.addItem(
            withTitle: "Clear Menu",
            action: #selector(NSDocumentController.clearRecentDocuments(_:)),
            keyEquivalent: ""
        )
        recent.submenu = recentMenu
        fileMenu.addItem(recent)
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)
        let generatedItems = fileMenu.items

        delegate.hideGeneratedNewSubmenu(in: mainMenu)
        delegate.hideGeneratedNewSubmenu(in: mainMenu)

        // SwiftUI reconciles these generated slots on scene changes. Detaching
        // duplicates can replace the native Recent submenu with an NSMenuItem placeholder.
        XCTAssertEqual(fileMenu.items, generatedItems)
        XCTAssertEqual(
            fileMenu.items.filter { !$0.isHidden }.map(\.title),
            ["New Window", "New Tab", "Open…", "Open Recent"]
        )
        XCTAssertTrue(recent.submenu === recentMenu)
        XCTAssertEqual(
            recentMenu.items.first?.action,
            #selector(NSDocumentController.clearRecentDocuments(_:))
        )

        // A scene rebuild can make either copy the first surviving command.
        fileMenu.removeItem(generatedItems[0])
        fileMenu.removeItem(generatedItems[1])
        delegate.hideGeneratedNewSubmenu(in: mainMenu)
        XCTAssertFalse(try XCTUnwrap(fileMenu.item(withTitle: "New Window")).isHidden)
        XCTAssertFalse(try XCTUnwrap(fileMenu.item(withTitle: "New Tab")).isHidden)
        XCTAssertTrue(recent.submenu === recentMenu)
    }

    func testMenuCleanupIgnoresUnrelatedNewSubmenusAndMissingMenus() {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "Commands", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "Commands")
        let newItem = NSMenuItem(title: "New", action: nil, keyEquivalent: "")
        let unrelatedNewMenu = NSMenu(title: "New")
        unrelatedNewMenu.addItem(withTitle: "New Profile", action: nil, keyEquivalent: "")
        newItem.submenu = unrelatedNewMenu
        fileMenu.addItem(newItem)
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.hideGeneratedNewSubmenu(in: mainMenu)
        delegate.hideGeneratedNewSubmenu(in: nil)
        delegate.configureFileMenu(in: nil)

        XCTAssertEqual(fileMenu.items.map(\.title), ["New", "Open…"])
        XCTAssertFalse(newItem.isHidden)
    }

    func testConfiguredFileMenuRehidesGeneratedSubmenuBeforeOpening() throws {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        let newItem = NSMenuItem(title: "New", action: nil, keyEquivalent: "")
        let newMenu = NSMenu(title: "New")
        newMenu.addItem(withTitle: "New Markdown Printer Window", action: nil, keyEquivalent: "n")
        newMenu.addItem(withTitle: "New Document", action: nil, keyEquivalent: "")
        newItem.submenu = newMenu
        fileMenu.addItem(newItem)
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.configureFileMenu(in: mainMenu)
        newItem.isHidden = false
        try XCTUnwrap(fileMenu.delegate).menuWillOpen?(fileMenu)
        XCTAssertTrue(newItem.isHidden)

        newItem.isHidden = false
        try XCTUnwrap(fileMenu.delegate).menuNeedsUpdate?(fileMenu)

        XCTAssertTrue(newItem.isHidden)
    }

    func testConfiguredFileMenuReinstallsReopenItemBeforeOpening() throws {
        let delegate = ApplicationLifecycleDelegate()
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        let recent = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        recent.submenu = NSMenu(title: "Open Recent")
        fileMenu.addItem(recent)
        fileMenu.addItem(withTitle: "Close", action: nil, keyEquivalent: "w")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.configureFileMenu(in: mainMenu)
        let first = try XCTUnwrap(fileMenu.item(withTitle: "Reopen Windows from Last Session"))
        fileMenu.removeItem(first)

        try XCTUnwrap(fileMenu.delegate).menuWillOpen?(fileMenu)

        let restored = try XCTUnwrap(
            fileMenu.item(withTitle: "Reopen Windows from Last Session")
        )
        XCTAssertEqual(fileMenu.index(of: restored), fileMenu.index(of: recent) + 1)
        XCTAssertFalse(restored.isEnabled)
    }

    func testApplicationLifecycleCallbacksKeepTheCurrentFileMenuConfigured() async {
        let delegate = ApplicationLifecycleDelegate()
        let application = NSApplication.shared
        let previousMainMenu: NSMenu? = application.mainMenu
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        let newItem = NSMenuItem(title: "New", action: nil, keyEquivalent: "")
        let newMenu = NSMenu(title: "New")
        newMenu.addItem(withTitle: "New Document", action: nil, keyEquivalent: "")
        newItem.submenu = newMenu
        fileMenu.addItem(newItem)
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        let helpMenu = NSMenu(title: "Help")
        helpMenu.addItem(
            withTitle: "Markdown Printer Help",
            action: #selector(NSApplication.showHelp(_:)),
            keyEquivalent: ""
        )
        helpItem.submenu = helpMenu
        mainMenu.addItem(helpItem)
        application.mainMenu = mainMenu
        defer { application.mainMenu = previousMainMenu }

        delegate.applicationDidFinishLaunching(
            Notification(name: NSApplication.didFinishLaunchingNotification, object: application)
        )
        XCTAssertTrue(newItem.isHidden)

        newItem.isHidden = false
        delegate.applicationDidUpdate(
            Notification(name: NSApplication.didUpdateNotification, object: application)
        )
        XCTAssertTrue(newItem.isHidden)

        helpMenu.removeAllItems()
        helpMenu.addItem(
            withTitle: "Markdown Printer Help",
            action: #selector(NSApplication.showHelp(_:)),
            keyEquivalent: ""
        )
        delegate.applicationDidBecomeActive(
            Notification(name: NSApplication.didBecomeActiveNotification, object: application)
        )
        XCTAssertEqual(
            helpMenu.items.map(\.title),
            ["Markdown Printer Help", "Keyboard Shortcuts", "Release Notes"]
        )

        newItem.isHidden = false
        let queuedUpdates = expectation(description: "Queued menu updates have completed")
        DispatchQueue.main.async { queuedUpdates.fulfill() }
        await fulfillment(of: [queuedUpdates], timeout: 2)
        XCTAssertTrue(newItem.isHidden)
    }

    func testNativePathAndContextMenuTrackingDoesNotReconfigureMainMenu() {
        let delegate = ApplicationLifecycleDelegate()
        let application = NSApplication.shared
        let previousMainMenu = application.mainMenu
        let mainMenu = NSMenu()
        let fileMenu = NSMenu(title: "File")
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)
        let generatedNew = NSMenuItem(title: "New", action: nil, keyEquivalent: "")
        let newSubmenu = NSMenu(title: "New")
        newSubmenu.addItem(withTitle: "New Document", action: nil, keyEquivalent: "")
        generatedNew.submenu = newSubmenu
        fileMenu.addItem(generatedNew)
        application.mainMenu = mainMenu
        defer { application.mainMenu = previousMainMenu }

        // Native document path menus and preview context menus are unrelated to
        // the application menu bar, even if their visible titles happen to match.
        for menu in [NSMenu(title: "Document Path"), NSMenu(title: "File"), newSubmenu] {
            delegate.menuDidBeginTracking(
                Notification(name: NSMenu.didBeginTrackingNotification, object: menu)
            )
            XCTAssertFalse(generatedNew.isHidden)
            XCTAssertEqual(fileMenu.items, [generatedNew])
        }
        delegate.menuDidBeginTracking(
            Notification(name: NSMenu.didBeginTrackingNotification, object: NSObject())
        )
        XCTAssertFalse(generatedNew.isHidden)

        delegate.menuDidBeginTracking(
            Notification(name: NSMenu.didBeginTrackingNotification, object: fileMenu)
        )
        XCTAssertTrue(generatedNew.isHidden)

        generatedNew.isHidden = false
        delegate.menuDidBeginTracking(
            Notification(name: NSMenu.didBeginTrackingNotification, object: mainMenu)
        )
        XCTAssertTrue(generatedNew.isHidden)
    }

    func testReopenLastSessionItemAppearsAfterOpenRecentAndTracksAvailability() throws {
        let suiteName = "ApplicationLifecycleDelegateTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let restoration = OpenDocumentRestorationController(defaults: defaults)
        let document = URL(fileURLWithPath: "/tmp/Reopen.md")
        restoration.workspaceCaptureProvider = {
            WorkspaceSnapshot(groups: [
                WorkspaceWindowGroup(
                    identifier: "window",
                    tabs: [.document(document, state: nil)],
                    selectedTabIndex: 0,
                    isTabBarVisible: false
                )
            ])
        }
        restoration.captureLastSession()
        var reopenCount = 0
        restoration.reopenLastSessionHandler = { reopenCount += 1 }

        let delegate = ApplicationLifecycleDelegate()
        delegate.documentRestorationController = restoration
        let mainMenu = NSMenu()
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Open…", action: nil, keyEquivalent: "o")
        let recent = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        recent.submenu = NSMenu(title: "Open Recent")
        fileMenu.addItem(recent)
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "Close", action: nil, keyEquivalent: "w")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        delegate.configureFileMenu(in: mainMenu)
        delegate.configureFileMenu(in: mainMenu)

        let reopenItems = fileMenu.items.filter {
            $0.title == "Reopen Windows from Last Session"
        }
        XCTAssertEqual(reopenItems.count, 1)
        let reopen = try XCTUnwrap(reopenItems.first)
        XCTAssertEqual(fileMenu.index(of: reopen), fileMenu.index(of: recent) + 1)
        XCTAssertTrue(reopen.isEnabled)
        delegate.reopenWindowsFromLastSession(nil)
        XCTAssertEqual(reopenCount, 1)

        restoration.documentDidOpen(at: document)
        delegate.hideGeneratedFileItems(in: mainMenu)
        XCTAssertFalse(reopen.isEnabled)
    }
}

@MainActor
private final class TestMenuDelegate: NSObject, NSMenuDelegate {
    private(set) var needsUpdateCount = 0
    private(set) var willOpenCount = 0

    func menuNeedsUpdate(_ menu: NSMenu) {
        needsUpdateCount += 1
    }

    func menuWillOpen(_ menu: NSMenu) {
        willOpenCount += 1
    }
}

private final class CloseTrackingWindow: NSWindow {
    private(set) var performCloseCount = 0

    override func performClose(_ sender: Any?) {
        performCloseCount += 1
    }
}

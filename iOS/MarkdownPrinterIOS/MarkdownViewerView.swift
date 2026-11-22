import MarkdownPrinterCore
import MarkdownPrinterMobileSupport
import SwiftUI
import UIKit

private struct RemoteImageLoadingRevision: Equatable {
    let documentRevision: UInt64
    let automaticallyDownload: Bool
}

private struct SectionNavigationRevision: Equatable {
    let documentRevision: UInt64
    let requestID: UUID?
}

struct MarkdownViewerView: View {
    @ObservedObject var session: MobileDocumentSession
    @Binding var linkedDocuments: [URL]
    var onClose: (() -> Void)? = nil
    var onNavigateBack: (() -> Void)? = nil
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(MobileDocumentSession.automaticRemoteImageDownloadsKey)
    private var automaticallyDownloadRemoteImages = true
    @Environment(\.mobileDocumentWindow) private var documentWindow
    @StateObject private var pdfPresenter = MobilePDFPresentationController()
    @State private var visibleBlock: String?
    @State private var didRestore = false
    @State private var restoredSearchOptions: MarkdownSearchOptions?
    @StateObject private var readerCommands = MobileReaderCommands()
    @State private var pendingCommand: MobileReaderCommandRequest?

    @State private var toolbarsVisible = true
    @State private var searchOptions = MarkdownSearchOptions()
    @State private var selectedMatchIndex = 0
    @State private var requestedAnchor: String?
    @State private var requestedAnchorRevision = UUID()
    @ObservedObject private var sectionNavigation = MobileSectionNavigation.shared
    @State private var showingShare = false
    @State private var sharedTemporaryURL: URL?
    @State private var actionError: String?
    @State private var searchFieldFocused = false

    private var matches: [MarkdownSearchMatch] {
        session.presentation?.searchIndex.matches(for: searchOptions) ?? []
    }

    private var selectedMatch: MarkdownSearchMatch? {
        guard !matches.isEmpty else { return nil }
        return matches[min(max(selectedMatchIndex, 0), matches.count - 1)]
    }

    private var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-ui-testing")
            && !ProcessInfo.processInfo.arguments.contains("-ui-testing-real-share")
    }

    private var backSwipeAction: (() -> Void)? {
        onNavigateBack ?? onClose
    }

    var body: some View {
        Group {
            if let presentation = session.presentation {
                MobileMarkdownContentView(
                    presentation: presentation,
                    selectedMatch: selectedMatch,
                    requestedAnchor: requestedAnchor,
                    requestedAnchorRevision: requestedAnchorRevision,
                    remoteImageCache: session.remoteImageCache,
                    remoteImageRevision: session.remoteImageRevision,
                    downloadingRemoteImageSources: session.downloadingRemoteImageSources,
                    onDownloadRemoteImage: downloadRemoteImage,
                    onDownloadAllRemoteImages: downloadAllRemoteImages,
                    onOpenURL: open,
                    onTapBackground: toggleToolbars,
                    visibleBlock: $visibleBlock
                )
            } else {
                ContentUnavailableView(
                    "No Markdown Document",
                    systemImage: "doc.text",
                    description: Text("Choose a Markdown file from the document browser.")
                )
            }
        }
        .background(Color(uiColor: .systemBackground))
        .modifier(PhoneBackGesture(gesture: leadingBackSwipeGesture))
        .overlay(alignment: .trailing) {
            if UIDevice.current.userInterfaceIdiom != .pad, let backSwipeAction {
                MobileBackSwipeEdgeView(edge: .trailing, onNavigateBack: backSwipeAction)
            }
        }
        .navigationTitle(session.sourceURL?.lastPathComponent ?? session.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(toolbarsVisible ? .visible : .hidden, for: .navigationBar)
        .toolbar {
            if let onClose {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back", systemImage: "chevron.backward", action: onClose)
                        .accessibilityIdentifier("browser-back-button")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: sharePDF) {
                    Image(systemName: "square.and.arrow.up")
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Share PDF")
                .accessibilityIdentifier("share-pdf-button")
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .frame(minWidth: 44, minHeight: 44)
                .background(PDFPresentationAnchor(presenter: pdfPresenter))
                .hoverEffect(.highlight)
                .contextMenu {
                    Button("Print PDF", systemImage: "printer", action: printPDF)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if toolbarsVisible {
                searchBar
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.bar)
                .overlay(alignment: .top) {
                    Divider()
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(MobileDocumentKeys(commands: readerCommands))
        .focusedSceneValue(\.markdownReaderCommands, readerCommands)
        .onAppear {
            readerCommands.send = { [request = $pendingCommand] action in
                request.wrappedValue = MobileReaderCommandRequest(action: action)
            }
            guard !didRestore else { return }
            let reader = documentWindow?.reader(for: session.sourceURL) ?? MobileReaderRestoration()
            let options = MarkdownSearchOptions(query: reader.query, matchCase: reader.matchCase, wholeWord: reader.wholeWord)
            restoredSearchOptions = options
            searchOptions = options
            selectedMatchIndex = reader.selectedMatch
            visibleBlock = reader.visibleBlock
            toolbarsVisible = reader.toolbarsVisible
            didRestore = true
        }
        .onChange(of: pendingCommand) { _, request in
            guard let request else { return }
            switch request.action {
            case .find: focusSearch()
            case .next: selectNextMatch()
            case .previous: selectPreviousMatch()
            case .share: sharePDF()
            case .print: printPDF()
            }
        }
        .onChange(of: readerRestoration) { _, state in
            guard didRestore else { return }
            let url = session.sourceURL
            // Programmatic scrolling can report its position during a view update.
            DispatchQueue.main.async { documentWindow?.saveReader(state, for: url) }
        }
        .task(id: SectionNavigationRevision(documentRevision: session.documentRevision,
                                             requestID: sectionNavigation.request(for: session.sourceURL)?.id)) {
            // Consume published requests after SwiftUI finishes installing the presentation.
            await Task.yield()
            guard !Task.isCancelled else { return }
            applySectionRequest()
        }
        .onSubmit(of: .search) { selectNextMatch() }
        .onChange(of: searchOptions) { _, options in
            if options != restoredSearchOptions { resetSearchSelection() }
            restoredSearchOptions = nil
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await session.monitorOpenFiles()
        }
        .task(id: RemoteImageLoadingRevision(
            documentRevision: session.documentRevision,
            automaticallyDownload: automaticallyDownloadRemoteImages
        )) {
            await session.loadRemoteImagesIfAvailable(automaticallyDownload: automaticallyDownloadRemoteImages)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if session.sourceTemporarilyUnavailable {
                Label("Source unavailable. Showing the last opened version.", systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.bar)
                    .accessibilityIdentifier("source-recovery-banner")
            }
        }
        .sheet(isPresented: $showingShare, onDismiss: cleanUpSharedFile) {
            if isUITesting {
                ShareSheetTestView(filename: pdfFilename)
            }
        }
        .alert(
            "Markdown Printer",
            isPresented: Binding(
                get: { actionError != nil || session.errorMessage != nil },
                set: { showing in
                    if !showing {
                        actionError = nil
                        if let error = session.errorMessage {
                            DispatchQueue.main.async {
                                if session.errorMessage == error { session.clearError() }
                            }
                        }
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(actionError ?? session.errorMessage ?? "An unknown error occurred.")
        }
        .overlay {
            if session.pdfState == .preparing {
                PDFProgressOverlay(cancel: session.cancelPDFGeneration)
            }
        }
        .onDisappear {
            searchFieldFocused = false
            session.cancelPDFGeneration()
            cleanUpSharedFile()
        }
    }

    @ViewBuilder
    private var searchBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button(action: focusSearch) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Find")
                .keyboardShortcut("f")
                MobileFindField(
                    text: $searchOptions.query,
                    isFocused: Binding(get: { searchFieldFocused }, set: { searchFieldFocused = $0 }),
                    onSearch: selectNextMatch,
                    onPrint: printPDF,
                    onPreviousSearch: selectPreviousMatch
                )
                if !searchOptions.query.isEmpty {
                    Button {
                        searchOptions.query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 44)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

            if searchFieldFocused {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        searchOptionsMenu
                        Text(matchSummary).font(.caption.monospacedDigit()).fixedSize()
                        Spacer(minLength: 4)
                        searchNavigation
                    }
                    VStack(spacing: 4) {
                        HStack {
                            searchOptionsMenu
                            Text(matchSummary).font(.caption.monospacedDigit())
                            Spacer()
                        }
                        HStack { Spacer(); searchNavigation }
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private var searchOptionsMenu: some View {
        Menu {
            Toggle("Match Case", isOn: $searchOptions.matchCase)
            Toggle("Whole Word", isOn: $searchOptions.wholeWord)
        } label: { Image(systemName: "textformat").frame(minWidth: 44, minHeight: 44) }
        .accessibilityLabel("Search options")
    }

    private var searchNavigation: some View {
        Group {
            Button(action: selectPreviousMatch) { Image(systemName: "chevron.up").frame(minWidth: 44, minHeight: 44) }
                .keyboardShortcut("g", modifiers: [.command, .shift])
                .disabled(matches.isEmpty).accessibilityLabel("Previous result")
            Button(action: selectNextMatch) { Image(systemName: "chevron.down").frame(minWidth: 44, minHeight: 44) }
                .keyboardShortcut("g")
                .disabled(matches.isEmpty).accessibilityLabel("Next result")
            Button("Done") { searchFieldFocused = false }.frame(minHeight: 44).keyboardShortcut(.cancelAction)
        }
    }

    private var readerRestoration: MobileReaderRestoration {
        var state = MobileReaderRestoration()
        state.query = searchOptions.query
        state.matchCase = searchOptions.matchCase
        state.wholeWord = searchOptions.wholeWord
        state.selectedMatch = selectedMatchIndex
        state.visibleBlock = visibleBlock
        state.toolbarsVisible = toolbarsVisible
        return state
    }

    private func focusSearch() {
        toolbarsVisible = true
        searchFieldFocused = true
    }

    private func printPDF() {
        toolbarsVisible = true
        searchFieldFocused = false
        preparePDF { data in
            do { try pdfPresenter.printPDF(data: data, filename: pdfFilename) { actionError = $0 } }
            catch { actionError = error.localizedDescription }
        }
    }

    private var matchSummary: String {
        guard !searchOptions.query.isEmpty else { return "" }
        guard !matches.isEmpty else { return "No Results" }
        return "\(selectedMatchIndex + 1) of \(matches.count)"
    }

    private var leadingBackSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 14)
            .onEnded { value in
                guard UIDevice.current.userInterfaceIdiom != .pad, value.startLocation.x <= 30 else { return }
                let predicted = value.predictedEndTranslation
                let travel = abs(predicted.width) > abs(value.translation.width)
                    ? predicted
                    : value.translation
                guard MobileBackSwipePolicy.shouldNavigateBack(
                    from: .leading,
                    horizontalTravel: travel.width,
                    verticalTravel: travel.height
                ) else { return }
                backSwipeAction?()
            }
    }

    private var pdfFilename: String {
        let source = session.sourceURL?.deletingPathExtension().lastPathComponent ?? session.title
        let sanitized = source.replacingOccurrences(of: "/", with: "-")
        return (sanitized.isEmpty ? "Markdown Document" : sanitized) + ".pdf"
    }

    private func toggleToolbars() {
        if searchFieldFocused {
            searchFieldFocused = false
            return
        }
        withAnimation(.easeInOut(duration: 0.18)) {
            toolbarsVisible.toggle()
        }
    }

    private func resetSearchSelection() {
        selectedMatchIndex = 0
        if let blockID = selectedMatch?.blockID { requestScroll(to: blockID) }
    }

    private func selectNextMatch() {
        guard !matches.isEmpty else { return }
        selectedMatchIndex = (selectedMatchIndex + 1) % matches.count
        if let blockID = selectedMatch?.blockID { requestScroll(to: blockID) }
    }

    private func selectPreviousMatch() {
        guard !matches.isEmpty else { return }
        selectedMatchIndex = (selectedMatchIndex - 1 + matches.count) % matches.count
        if let blockID = selectedMatch?.blockID { requestScroll(to: blockID) }
    }

    private func open(_ url: URL) {
        if let source = RemoteImageActionURL.downloadSource(from: url) {
            downloadRemoteImage(source)
            return
        }
        if case let .definition(label)? = MobileFootnoteLink.target(from: url) {
            requestScroll(to: "footnote-\(label)")
            return
        }
        if let fragment = MarkdownLinkTarget.sectionFragment(from: url, sourceURL: session.sourceURL) {
            scrollToSection(fragment)
            return
        }
        if let target = MarkdownLinkTarget.localTarget(from: url) {
            if target.fragment != nil { sectionNavigation.enqueue(target) }
            linkedDocuments.append(target.fileURL)
            return
        }
        UIApplication.shared.open(url)
    }

    private func requestScroll(to blockID: String) {
        requestedAnchor = blockID
        requestedAnchorRevision = UUID()
    }

    private func scrollToSection(_ fragment: String) {
        guard let presentation = session.presentation else { return }
        if let section = presentation.sectionCatalog.section(for: fragment) {
            requestScroll(to: section.blockID)
        } else if fragment.isEmpty, let first = presentation.blocks.first {
            requestScroll(to: first.id)
        } else { actionError = MarkdownNavigationError.sectionNotFound(fragment).localizedDescription }
    }

    private func applySectionRequest() {
        guard session.presentation != nil, let request = sectionNavigation.request(for: session.sourceURL) else { return }
        if let fragment = request.fragment { scrollToSection(fragment) }
        sectionNavigation.complete(request)
    }

    private func downloadRemoteImage(_ source: String) {
        Task { await session.downloadRemoteImage(source: source) }
    }

    private func downloadAllRemoteImages() {
        Task { await session.downloadAllRemoteImages() }
    }

    private func sharePDF() {
        toolbarsVisible = true
        searchFieldFocused = false
        preparePDF { data in
            do {
                if isUITesting {
                    let url = try MobilePDFShareStore.write(data: data, filename: pdfFilename)
                    sharedTemporaryURL = url
                    showingShare = true
                } else {
                    try pdfPresenter.share(data: data, filename: pdfFilename)
                }
            } catch {
                actionError = error.localizedDescription
            }
        }
    }

    private func preparePDF(completion: @escaping (Data) -> Void) {
        Task {
            do {
                let data = try await session.pdfData()
                // Allow the toolbar's presentation anchor to lay out after a keyboard command.
                await Task.yield()
                completion(data)
            } catch is CancellationError {
                return
            } catch {
                actionError = error.localizedDescription
            }
        }
    }

    private func cleanUpSharedFile() {
        guard let sharedTemporaryURL else { return }
        try? FileManager.default.removeItem(at: sharedTemporaryURL.deletingLastPathComponent())
        self.sharedTemporaryURL = nil
    }
}

private struct ShareSheetTestView: View {
    let filename: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: "doc.richtext")
                    .font(.largeTitle)
                Text("PDF Ready to Share")
                    .font(.headline)
                Text(filename)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Share PDF")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct MobileBackSwipeEdgeView: View {
    let edge: MobileBackSwipeEdge
    let onNavigateBack: () -> Void

    var body: some View {
        Color.clear
            .frame(width: 30)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 14)
                    .onEnded { value in
                        let predicted = value.predictedEndTranslation
                        let travel = abs(predicted.width) > abs(value.translation.width)
                            ? predicted
                            : value.translation
                        guard MobileBackSwipePolicy.shouldNavigateBack(
                            from: edge,
                            horizontalTravel: travel.width,
                            verticalTravel: travel.height
                        ) else { return }
                        onNavigateBack()
                    }
            )
            .padding(.vertical, 56)
            .accessibilityHidden(true)
    }
}

private struct PDFProgressOverlay: View {
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Preparing PDF…")
                .font(.headline)
            Button("Cancel", role: .cancel, action: cancel)
        }
        .padding(24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .shadow(radius: 12)
        .accessibilityElement(children: .combine)
    }
}

private struct PhoneBackGesture<BackGesture: Gesture>: ViewModifier {
    let gesture: BackGesture
    @ViewBuilder func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad { content }
        else { content.simultaneousGesture(gesture) }
    }
}

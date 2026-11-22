import MarkdownPrinterCore
import MarkdownPrinterMobileSupport
import SwiftUI
import UIKit

struct MobileMarkdownContentView: View {
    let presentation: MobileMarkdownPresentation
    let selectedMatch: MarkdownSearchMatch?
    let requestedAnchor: String?
    let requestedAnchorRevision: UUID
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void
    let onOpenURL: (URL) -> Void
    let onTapBackground: () -> Void
    @Binding var visibleBlock: String?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(presentation.blocks.enumerated()), id: \.element.id) { index, block in
                        MobileRenderedBlockView(
                            block: block.block,
                            blockID: block.id,
                            baseURL: presentation.sourceURL?.deletingLastPathComponent(),
                            footnoteNumbers: presentation.footnoteNumbers,
                            selectedRange: selectedMatch?.blockID == block.id ? selectedMatch?.range : nil,
                            remoteImageCache: remoteImageCache,
                            remoteImageRevision: remoteImageRevision,
                            downloadingRemoteImageSources: downloadingRemoteImageSources,
                            onDownloadRemoteImage: onDownloadRemoteImage,
                            onDownloadAllRemoteImages: onDownloadAllRemoteImages,
                            previousBlock: index > 0 ? presentation.blocks[index - 1].block : nil
                        )
                        .id(block.id)
                    }

                    if !presentation.footnotes.isEmpty {
                        Text("Notes")
                            .font(.custom("Avenir Next Demi Bold", size: 19, relativeTo: .headline))
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 18)
                            .padding(.bottom, 8)
                        ForEach(presentation.footnotes) { footnote in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(footnote.number).")
                                    .font(.custom("Avenir Next", size: 14, relativeTo: .footnote))
                                    .foregroundStyle(.secondary)
                                MobileInlineText(
                                    nodes: footnote.content,
                                    baseURL: presentation.sourceURL?.deletingLastPathComponent(),
                                    footnoteNumbers: presentation.footnoteNumbers,
                                    style: .footnote,
                                    selectedRange: selectedMatch?.blockID == footnote.id
                                        ? selectedMatch?.range.shifted(by: -"\(footnote.number). ".utf16.count)
                                        : nil,
                                    remoteImageCache: remoteImageCache,
                                    remoteImageRevision: remoteImageRevision,
                                    downloadingRemoteImageSources: downloadingRemoteImageSources,
                                    onDownloadRemoteImage: onDownloadRemoteImage,
                                    onDownloadAllRemoteImages: onDownloadAllRemoteImages
                                )
                            }
                            .padding(.bottom, 6)
                            .id(footnote.id)
                        }
                    }
                }
                .scrollTargetLayout()
                .frame(maxWidth: 720, alignment: .leading)
                .padding(.horizontal, 22)
                .padding(.top, 18)
                .padding(.bottom, 48)
                .frame(maxWidth: .infinity)
            }
            .scrollPosition(id: $visibleBlock, anchor: .top)
            .scrollDismissesKeyboard(.interactively)
            .textSelection(.enabled)
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded(onTapBackground))
            .environment(\.openURL, OpenURLAction { url in
                DispatchQueue.main.async { onOpenURL(url) }
                return .handled
            })
            .task(id: requestedAnchorRevision) {
                guard let anchor = requestedAnchor else { return }
                let parts = anchor.split(separator: "-")
                if parts.count > 2, parts.first == "block" { proxy.scrollTo(parts.prefix(2).joined(separator: "-"), anchor: .top) }
                await Task.yield()
                guard !Task.isCancelled else { return }
                proxy.scrollTo(anchor, anchor: .top)
            }
        }
    }
}

private struct MobileRenderedBlockView: View {
    let block: MarkdownBlock
    let blockID: String
    let baseURL: URL?
    let footnoteNumbers: [String: Int]
    let selectedRange: NSRange?
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void
    var previousBlock: MarkdownBlock? = nil

    var body: some View {
        Group {
            switch block {
            case let .heading(level, content):
                MobileInlineText(
                    nodes: content,
                    baseURL: baseURL,
                    footnoteNumbers: footnoteNumbers,
                    style: .heading(level),
                    selectedRange: selectedRange,
                    remoteImageCache: remoteImageCache,
                    remoteImageRevision: remoteImageRevision,
                    downloadingRemoteImageSources: downloadingRemoteImageSources,
                    onDownloadRemoteImage: onDownloadRemoteImage,
                    onDownloadAllRemoteImages: onDownloadAllRemoteImages
                )
                .accessibilityAddTraits(.isHeader)
                .id(blockID)
                .padding(.top, MobileHeadingTypography.spacingBefore(level: level, after: previousBlock))
                .padding(.bottom, HeadingTypography(level: level).spacingAfter * 1.7)
            case let .paragraph(content):
                MobileParagraphView(
                    content: content,
                    baseURL: baseURL,
                    footnoteNumbers: footnoteNumbers,
                    selectedRange: selectedRange,
                    remoteImageCache: remoteImageCache,
                    remoteImageRevision: remoteImageRevision,
                    downloadingRemoteImageSources: downloadingRemoteImageSources,
                    onDownloadRemoteImage: onDownloadRemoteImage,
                    onDownloadAllRemoteImages: onDownloadAllRemoteImages
                )
                .padding(.bottom, 11)
            case let .blockquote(children):
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.secondary.opacity(0.55))
                        .frame(width: 3)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(children.enumerated()), id: \.offset) { index, child in
                            MobileRenderedBlockView(
                                block: child,
                                blockID: "\(blockID)-quote-\(index)",
                                baseURL: baseURL,
                                footnoteNumbers: footnoteNumbers,
                                selectedRange: nil,
                                remoteImageCache: remoteImageCache,
                                remoteImageRevision: remoteImageRevision,
                                downloadingRemoteImageSources: downloadingRemoteImageSources,
                                onDownloadRemoteImage: onDownloadRemoteImage,
                                onDownloadAllRemoteImages: onDownloadAllRemoteImages,
                                previousBlock: index > 0 ? children[index - 1] : nil
                            )
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.bottom, 7)
                .background(selectedBackground)
            case let .list(items, ordered, start, _):
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(listMarker(item: item, index: index, ordered: ordered, start: start))
                                .textSelection(.disabled)
                                .accessibilityLabel(item.checked.map { $0 ? "Completed" : "Not completed" } ?? (ordered ? "Item \(start + index)" : "List item"))
                                .font(.custom("Avenir Next", size: 17, relativeTo: .body))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 22, alignment: .trailing)
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(Array(item.blocks.enumerated()), id: \.offset) { childIndex, child in
                                    MobileRenderedBlockView(
                                        block: child,
                                        blockID: "\(blockID)-item-\(index)-\(childIndex)",
                                        baseURL: baseURL,
                                        footnoteNumbers: footnoteNumbers,
                                        selectedRange: nil,
                                        remoteImageCache: remoteImageCache,
                                        remoteImageRevision: remoteImageRevision,
                                        downloadingRemoteImageSources: downloadingRemoteImageSources,
                                        onDownloadRemoteImage: onDownloadRemoteImage,
                                        onDownloadAllRemoteImages: onDownloadAllRemoteImages,
                                        previousBlock: childIndex > 0 ? item.blocks[childIndex - 1] : nil
                                    )
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 11)
                .background(selectedBackground)
            case let .codeBlock(language, code):
                ScrollView(.horizontal) {
                    VStack(alignment: .leading, spacing: 5) {
                        if let language, !language.isEmpty {
                            Text(language)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                        }
                        Text(highlightedVerbatim(code))
                            .font(.system(.callout, design: .monospaced))
                            .fixedSize(horizontal: true, vertical: false)
                            .accessibilityIdentifier("markdown-code-block")
                    }
                    .padding(12)
                }
                .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                .padding(.vertical, 4)
                .padding(.bottom, 10)
            case let .rawHTML(source):
                if let reference = HTMLImageReference(html: source) {
                    MobileMarkdownImageView(
                        alt: reference.alternativeText,
                        source: reference.source,
                        requestedWidth: reference.requestedWidth.map { CGFloat($0) },
                        baseURL: baseURL,
                        remoteImageCache: remoteImageCache,
                        remoteImageRevision: remoteImageRevision,
                        isDownloading: downloadingRemoteImageSources.contains(reference.source),
                        onDownloadRemoteImage: onDownloadRemoteImage,
                        onDownloadAllRemoteImages: onDownloadAllRemoteImages
                    )
                    .padding(.bottom, 10)
                } else {
                    ScrollView(.horizontal) {
                        Text(highlightedVerbatim(source))
                            .font(.system(.callout, design: .monospaced))
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(12)
                    }
                    .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    .padding(.bottom, 10)
                }
            case .thematicBreak:
                Divider()
                    .padding(.vertical, 14)
            case .footnoteDefinition:
                EmptyView()
            case let .table(headers, alignments, rows):
                MobileMarkdownTableView(
                    headers: headers,
                    alignments: alignments,
                    rows: rows,
                    baseURL: baseURL,
                    footnoteNumbers: footnoteNumbers,
                    remoteImageCache: remoteImageCache,
                    remoteImageRevision: remoteImageRevision,
                    downloadingRemoteImageSources: downloadingRemoteImageSources,
                    onDownloadRemoteImage: onDownloadRemoteImage,
                    onDownloadAllRemoteImages: onDownloadAllRemoteImages
                )
                .padding(.vertical, 7)
                .padding(.bottom, 10)
                .background(selectedBackground)
            }
        }
        .accessibilityIdentifier(blockID)
    }

    private var selectedBackground: some View {
        RoundedRectangle(cornerRadius: 5)
            .fill(selectedRange == nil ? Color.clear : Color.yellow.opacity(0.24))
    }

    private func listMarker(
        item: MarkdownListItem,
        index: Int,
        ordered: Bool,
        start: Int
    ) -> String {
        if let checked = item.checked { return checked ? "☑" : "☐" }
        return ordered ? "\(start + index)." : "•"
    }

    private func highlightedVerbatim(_ value: String) -> AttributedString {
        var attributed = AttributedString(value)
        guard let selectedRange,
              let range = Range(selectedRange, in: value),
              let lower = AttributedString.Index(range.lowerBound, within: attributed),
              let upper = AttributedString.Index(range.upperBound, within: attributed) else {
            return attributed
        }
        attributed[lower..<upper].backgroundColor = .yellow.opacity(0.55)
        return attributed
    }
}

private struct MobileParagraphView: View {
    let content: [InlineNode]
    let baseURL: URL?
    let footnoteNumbers: [String: Int]
    let selectedRange: NSRange?
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void

    var body: some View {
        let groups = paragraphGroups
        VStack(alignment: .leading, spacing: 9) {
            ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                switch group {
                case let .text(nodes):
                    MobileInlineText(
                        nodes: nodes,
                        baseURL: baseURL,
                        footnoteNumbers: footnoteNumbers,
                        style: .body,
                        selectedRange: selectedRange,
                        remoteImageCache: remoteImageCache,
                        remoteImageRevision: remoteImageRevision,
                        downloadingRemoteImageSources: downloadingRemoteImageSources,
                        onDownloadRemoteImage: onDownloadRemoteImage,
                        onDownloadAllRemoteImages: onDownloadAllRemoteImages
                    )
                case let .image(alt, source, requestedWidth):
                    MobileMarkdownImageView(
                        alt: alt,
                        source: source,
                        requestedWidth: requestedWidth,
                        baseURL: baseURL,
                        remoteImageCache: remoteImageCache,
                        remoteImageRevision: remoteImageRevision,
                        isDownloading: downloadingRemoteImageSources.contains(source),
                        onDownloadRemoteImage: onDownloadRemoteImage,
                        onDownloadAllRemoteImages: onDownloadAllRemoteImages
                    )
                }
            }
        }
    }

    private var paragraphGroups: [ParagraphGroup] {
        var result: [ParagraphGroup] = []
        var pending: [InlineNode] = []
        for node in content {
            let image: (alt: String, source: String, requestedWidth: CGFloat?)?
            switch node {
            case let .image(alt, source, _):
                image = (alt, source, nil)
            case let .rawHTML(source):
                image = HTMLImageReference(html: source).map {
                    ($0.alternativeText, $0.source, $0.requestedWidth.map { CGFloat($0) })
                }
            default:
                image = nil
            }
            if let image {
                if !pending.isEmpty {
                    result.append(.text(pending))
                    pending = []
                }
                result.append(.image(
                    alt: image.alt,
                    source: image.source,
                    requestedWidth: image.requestedWidth
                ))
            } else {
                pending.append(node)
            }
        }
        if !pending.isEmpty { result.append(.text(pending)) }
        return result.isEmpty ? [.text(content)] : result
    }

    private enum ParagraphGroup {
        case text([InlineNode])
        case image(alt: String, source: String, requestedWidth: CGFloat?)
    }
}

private struct MobileMarkdownImageView: View {
    let alt: String
    let source: String
    let requestedWidth: CGFloat?
    let baseURL: URL?
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let isDownloading: Bool
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void

    @ViewBuilder
    var body: some View {
        let _ = remoteImageRevision
        switch MobileImageResolver(remoteImageCache: remoteImageCache).resolve(
            source: source,
            relativeTo: baseURL
        ) {
        case let .local(url):
            if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: requestedWidth ?? .infinity)
                    .accessibilityLabel(alt.isEmpty ? "Markdown image" : alt)
                    .accessibilityIdentifier("remote-image-loaded")
            } else {
                placeholder(.inaccessible)
            }
        case .placeholder(.remote):
            Button {
                onDownloadRemoteImage(source)
            } label: {
                placeholder(.remote)
            }
            .buttonStyle(.plain)
            .disabled(isDownloading)
            .contextMenu {
                Button("Download Image", systemImage: "arrow.down.circle") {
                    onDownloadRemoteImage(source)
                }
                Button("Download All Images", systemImage: "square.and.arrow.down.on.square") {
                    onDownloadAllRemoteImages()
                }
            }
            .accessibilityIdentifier("remote-image-placeholder")
        case let .placeholder(reason):
            placeholder(reason)
        }
    }

    private func placeholder(_ reason: MobileImagePlaceholderReason) -> some View {
        Label {
            if isDownloading && reason == .remote {
                Text(alt.isEmpty ? "Downloading image…" : "Downloading image: \(alt)…")
            } else if reason == .remote {
                Text(alt.isEmpty ? "Tap to download remote image" : "Tap to download: \(alt)")
            } else {
                Text(alt.isEmpty ? reason.message : "\(reason.message): \(alt)")
            }
        } icon: {
            if isDownloading && reason == .remote {
                ProgressView()
            } else {
                Image(systemName: reason == .remote ? "arrow.down.circle" : "photo.badge.exclamationmark")
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 88)
        .padding()
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct MobileMarkdownTableView: View {
    @State private var availableWidth: CGFloat = 0
    @ScaledMetric(relativeTo: .subheadline) private var minimumCellWidth: CGFloat = 142
    private let horizontalCellPadding: CGFloat = 9
    private let ruleWidth: CGFloat = 0.5
    let headers: [[InlineNode]]
    let alignments: [TableAlignment]
    let rows: [[[InlineNode]]]
    let baseURL: URL?
    let footnoteNumbers: [String: Int]
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void

    var body: some View {
        let allRows = [headers] + rows
        let columnCount = max(1, allRows.map(\.count).max() ?? 1)
        let paddingWidth = 2 * horizontalCellPadding
        let columnWidth = max(minimumCellWidth + paddingWidth, (availableWidth - ruleWidth) / CGFloat(columnCount))
        ScrollView(.horizontal) {
            VStack(spacing: 0) {
                ForEach(Array(allRows.enumerated()), id: \.offset) { rowIndex, row in
                    MobileTableRowLayout(columnWidth: columnWidth) {
                        ForEach(0..<columnCount, id: \.self) { column in
                            MobileTableCellContentView(
                                nodes: column < row.count ? row[column] : [],
                                baseURL: baseURL,
                                footnoteNumbers: footnoteNumbers,
                                style: rowIndex == 0 ? .tableHeader : .tableBody,
                                remoteImageCache: remoteImageCache,
                                remoteImageRevision: remoteImageRevision,
                                downloadingRemoteImageSources: downloadingRemoteImageSources,
                                onDownloadRemoteImage: onDownloadRemoteImage,
                                onDownloadAllRemoteImages: onDownloadAllRemoteImages
                            )
                            .frame(width: columnWidth - paddingWidth, alignment: alignment(at: column))
                            .padding(.horizontal, horizontalCellPadding)
                            .padding(.vertical, 8)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .accessibilityIdentifier("markdown-table-\(rowIndex)-\(column)")
                        }
                    }
                    .background(rowIndex == 0 ? Color.secondary.opacity(0.13) : Color.clear)
                    .overlay {
                        MobileTableRowRules(
                            columnCount: columnCount,
                            drawsTopEdge: rowIndex == 0
                        )
                        .stroke(Color.secondary.opacity(0.28), lineWidth: ruleWidth)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
            }
            .padding(ruleWidth / 2)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { availableWidth = $0 }
    }

    private func alignment(at index: Int) -> Alignment {
        guard index < alignments.count else { return .leading }
        switch alignments[index] {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }
}

/// Measure wrapped content without a height constraint, then give all cells
/// in the row the same bounds. The row, not the individual labels, owns the rules.
private struct MobileTableRowLayout: Layout {
    let columnWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let cellProposal = ProposedViewSize(width: columnWidth, height: nil)
        return CGSize(
            width: CGFloat(subviews.count) * columnWidth,
            height: subviews.map { $0.sizeThatFits(cellProposal).height }.max() ?? 0
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cellProposal = ProposedViewSize(width: columnWidth, height: bounds.height)
        for (column, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + CGFloat(column) * columnWidth, y: bounds.minY),
                anchor: .topLeading,
                proposal: cellProposal
            )
        }
    }
}

private struct MobileTableRowRules: Shape {
    let columnCount: Int
    let drawsTopEdge: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width / CGFloat(columnCount)
        for column in 0...columnCount {
            let x = rect.minX + CGFloat(column) * width
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }

        if drawsTopEdge {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        }
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

private struct MobileTableCellContentView: View {
    let nodes: [InlineNode]
    let baseURL: URL?
    let footnoteNumbers: [String: Int]
    let style: MobileInlineText.Style
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                switch group {
                case let .text(nodes):
                    MobileInlineText(
                        nodes: nodes,
                        baseURL: baseURL,
                        footnoteNumbers: footnoteNumbers,
                        style: style,
                        selectedRange: nil,
                        remoteImageCache: remoteImageCache,
                        remoteImageRevision: remoteImageRevision,
                        downloadingRemoteImageSources: downloadingRemoteImageSources,
                        onDownloadRemoteImage: onDownloadRemoteImage,
                        onDownloadAllRemoteImages: onDownloadAllRemoteImages
                    )
                case let .image(alt, source, requestedWidth):
                    MobileMarkdownImageView(
                        alt: alt,
                        source: source,
                        requestedWidth: min(requestedWidth ?? 124, 124),
                        baseURL: baseURL,
                        remoteImageCache: remoteImageCache,
                        remoteImageRevision: remoteImageRevision,
                        isDownloading: downloadingRemoteImageSources.contains(source),
                        onDownloadRemoteImage: onDownloadRemoteImage,
                        onDownloadAllRemoteImages: onDownloadAllRemoteImages
                    )
                }
            }
        }
    }

    private var groups: [MobileInlineContentGroup] {
        splitMobileInlineContent(nodes)
    }
}

private enum MobileInlineContentGroup {
    case text([InlineNode])
    case image(alt: String, source: String, requestedWidth: CGFloat?)
}

private func splitMobileInlineContent(_ nodes: [InlineNode]) -> [MobileInlineContentGroup] {
    var result: [MobileInlineContentGroup] = []
    var pending: [InlineNode] = []
    for node in nodes {
        let image: (alt: String, source: String, requestedWidth: CGFloat?)?
        switch node {
        case let .image(alt, source, _):
            image = (alt, source, nil)
        case let .rawHTML(source):
            image = HTMLImageReference(html: source).map {
                ($0.alternativeText, $0.source, $0.requestedWidth.map { CGFloat($0) })
            }
        default:
            image = nil
        }
        if let image {
            if !pending.isEmpty {
                result.append(.text(pending))
                pending = []
            }
            result.append(.image(
                alt: image.alt,
                source: image.source,
                requestedWidth: image.requestedWidth
            ))
        } else {
            pending.append(node)
        }
    }
    if !pending.isEmpty { result.append(.text(pending)) }
    return result.isEmpty ? [.text(nodes)] : result
}

private struct MobileInlineText: View {
    @Environment(\.openMarkdownWindow) private var openInNewWindow
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    enum Style {
        case body
        case heading(Int)
        case footnote
        case tableHeader
        case tableBody
    }

    let nodes: [InlineNode]
    let baseURL: URL?
    let footnoteNumbers: [String: Int]
    let style: Style
    let selectedRange: NSRange?
    let remoteImageCache: RemoteImageCache
    let remoteImageRevision: UInt64
    let downloadingRemoteImageSources: Set<String>
    let onDownloadRemoteImage: (String) -> Void
    let onDownloadAllRemoteImages: () -> Void

    @ViewBuilder
    var body: some View {
        let _ = remoteImageRevision
        let text = Text(attributedText)
            .fixedSize(horizontal: false, vertical: true)
        if !remoteReferences.isEmpty || (openInNewWindow != nil && !localMarkdownLinks.isEmpty) {
            text.contextMenu {
                if let openInNewWindow {
                    ForEach(localMarkdownLinks, id: \.url) { link in
                        Button("Open “\(link.label)” in New Window", systemImage: "macwindow.badge.plus") { openInNewWindow(link.url) }
                    }
                }
                if let remoteSource = remoteReferences.first?.source {
                    Button("Download Image", systemImage: "arrow.down.circle") { onDownloadRemoteImage(remoteSource) }
                        .disabled(downloadingRemoteImageSources.contains(remoteSource))
                    Button("Download All Images", systemImage: "square.and.arrow.down.on.square", action: onDownloadAllRemoteImages)
                }
            }
        } else {
            text
        }
    }

    private var localMarkdownLinks: [(label: String, url: URL)] {
        MobileMarkdownWindowLinks.links(in: nodes, relativeTo: baseURL)
    }

    private var remoteReferences: [RemoteImageReference] {
        RemoteImageCatalog.references(in: nodes).filter {
            remoteImageCache.cachedFileURL(for: $0.source) == nil
        }
    }

    private var attributedText: AttributedString {
        let _ = dynamicTypeSize
        let baseFont = scaledFont
        let output = NSMutableAttributedString(string: "")
        append(nodes, to: output, baseFont: baseFont)
        if let selectedRange, NSMaxRange(selectedRange) <= output.length {
            output.addAttribute(
                .backgroundColor,
                value: UIColor.systemYellow.withAlphaComponent(0.48),
                range: selectedRange
            )
        }
        return AttributedString(output)
    }

    private var scaledFont: UIFont {
        let name: String
        let size: CGFloat
        let textStyle: UIFont.TextStyle
        switch style {
        case .body:
            name = "AvenirNext-Regular"
            size = 17
            textStyle = .body
        case let .heading(level):
            return MobileHeadingTypography.readerFont(level: level)
        case .footnote:
            name = "AvenirNext-Regular"
            size = 14
            textStyle = .footnote
        case .tableHeader:
            name = "AvenirNext-DemiBold"
            size = 14
            textStyle = .subheadline
        case .tableBody:
            name = "AvenirNext-Regular"
            size = 14
            textStyle = .subheadline
        }
        let font = UIFont(name: name, size: size) ?? UIFont.systemFont(ofSize: size)
        return UIFontMetrics(forTextStyle: textStyle).scaledFont(for: font)
    }

    private func append(_ nodes: [InlineNode], to output: NSMutableAttributedString, baseFont: UIFont) {
        for node in nodes {
            switch node {
            case let .text(text):
                output.append(NSAttributedString(string: text, attributes: baseAttributes(font: baseFont)))
            case let .emphasis(children):
                append(children, to: output, baseFont: variant(baseFont, italic: true))
            case let .strong(children):
                append(children, to: output, baseFont: variant(baseFont, bold: true))
            case let .underline(children):
                let start = output.length
                append(children, to: output, baseFont: baseFont)
                output.addAttribute(
                    .underlineStyle,
                    value: NSUnderlineStyle.single.rawValue,
                    range: NSRange(location: start, length: output.length - start)
                )
            case let .strikethrough(children):
                let start = output.length
                append(children, to: output, baseFont: baseFont)
                output.addAttribute(
                    .strikethroughStyle,
                    value: NSUnderlineStyle.single.rawValue,
                    range: NSRange(location: start, length: output.length - start)
                )
            case let .code(code):
                output.append(
                    NSAttributedString(
                        string: code,
                        attributes: [
                            .font: UIFont.monospacedSystemFont(
                                ofSize: max(12, baseFont.pointSize * 0.9),
                                weight: .regular
                            ),
                            .foregroundColor: UIColor.label,
                            .backgroundColor: UIColor.secondarySystemBackground
                        ]
                    )
                )
            case let .link(children, destination, _):
                let start = output.length
                append(children, to: output, baseFont: baseFont)
                if let url = MarkdownLinkTarget.resolvedURL(for: destination, relativeTo: baseURL) {
                    output.addAttributes(
                        [.link: url, .foregroundColor: UIColor.link],
                        range: NSRange(location: start, length: output.length - start)
                    )
                }
            case let .footnoteReference(label):
                let value = footnoteNumbers[label].map(String.init) ?? label
                output.append(
                    NSAttributedString(
                        string: value,
                        attributes: [
                            .font: UIFontMetrics(forTextStyle: .caption2).scaledFont(
                                for: UIFont(name: "AvenirNext-Regular", size: 11)
                                    ?? UIFont.systemFont(ofSize: 11)
                            ),
                            .foregroundColor: UIColor.link,
                            .baselineOffset: baseFont.pointSize * 0.28,
                            .link: MobileFootnoteLink.url(for: .definition(label))
                        ]
                    )
                )
            case let .image(alt, source, _):
                output.append(imagePlaceholder(alt: alt, source: source, baseFont: baseFont))
            case let .rawHTML(source):
                if let reference = HTMLImageReference(html: source) {
                    output.append(imagePlaceholder(
                        alt: reference.alternativeText,
                        source: reference.source,
                        baseFont: baseFont
                    ))
                } else {
                    output.append(
                        NSAttributedString(
                            string: source,
                            attributes: [
                                .font: UIFont.monospacedSystemFont(ofSize: baseFont.pointSize * 0.9, weight: .regular),
                                .foregroundColor: UIColor.label,
                                .backgroundColor: UIColor.secondarySystemBackground
                            ]
                        )
                    )
                }
            case .softBreak:
                output.append(NSAttributedString(string: "\n", attributes: baseAttributes(font: baseFont)))
            case .hardBreak:
                output.append(NSAttributedString(string: "\n", attributes: baseAttributes(font: baseFont)))
            }
        }
    }

    private func baseAttributes(font: UIFont) -> [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: UIColor.label]
    }

    private func imagePlaceholder(
        alt: String,
        source: String,
        baseFont: UIFont
    ) -> NSAttributedString {
        let isUncachedRemote = RemoteImageReference.remoteURL(from: source) != nil
            && remoteImageCache.cachedFileURL(for: source) == nil
        let description = alt.isEmpty ? source : alt
        var attributes: [NSAttributedString.Key: Any] = [
            .font: variant(baseFont, italic: true),
            .foregroundColor: isUncachedRemote ? UIColor.link : UIColor.secondaryLabel
        ]
        let label: String
        if isUncachedRemote {
            label = "[Tap to download: \(description)]"
            attributes[.link] = RemoteImageActionURL.downloadURL(for: source)
        } else {
            label = "[Image: \(description)]"
        }
        return NSAttributedString(string: label, attributes: attributes)
    }

    private func variant(_ font: UIFont, bold: Bool = false, italic: Bool = false) -> UIFont {
        MobileHeadingTypography.applyingTraits(to: font, bold: bold, italic: italic)
    }
}

private extension NSRange {
    func shifted(by offset: Int) -> NSRange? {
        let location = self.location + offset
        guard location >= 0 else { return nil }
        return NSRange(location: location, length: length)
    }
}

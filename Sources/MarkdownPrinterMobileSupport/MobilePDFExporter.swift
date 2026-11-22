#if canImport(UIKit)
import Foundation
import MarkdownPrinterCore
import UIKit

public struct MobilePDFConfiguration: Equatable, Sendable {
    public static let letter = MobilePDFConfiguration()

    public var pageSize: CGSize
    public var margins: UIEdgeInsets
    public var bodyFontSize: CGFloat
    public var codeBlockPadding: CGFloat

    public init(
        pageSize: CGSize = CGSize(width: 612, height: 792),
        margins: UIEdgeInsets = UIEdgeInsets(top: 54, left: 54, bottom: 54, right: 54),
        bodyFontSize: CGFloat = 10,
        codeBlockPadding: CGFloat = 8
    ) {
        self.pageSize = pageSize
        self.margins = margins
        self.bodyFontSize = bodyFontSize
        self.codeBlockPadding = codeBlockPadding
    }

    public var contentWidth: CGFloat {
        max(1, pageSize.width - margins.left - margins.right)
    }

    public var contentHeight: CGFloat {
        max(1, pageSize.height - margins.top - margins.bottom)
    }

    public static func == (lhs: MobilePDFConfiguration, rhs: MobilePDFConfiguration) -> Bool {
        lhs.pageSize == rhs.pageSize
            && lhs.margins.top == rhs.margins.top
            && lhs.margins.left == rhs.margins.left
            && lhs.margins.bottom == rhs.margins.bottom
            && lhs.margins.right == rhs.margins.right
            && lhs.bodyFontSize == rhs.bodyFontSize
            && lhs.codeBlockPadding == rhs.codeBlockPadding
    }
}

public enum MobilePDFExporterError: LocalizedError, Equatable, Sendable {
    case renderingFailed

    public var errorDescription: String? {
        "The PDF could not be rendered."
    }
}

public struct MobilePDFExporter: Sendable {
    public let configuration: MobilePDFConfiguration
    public let remoteImageCache: RemoteImageCache?

    public init(
        configuration: MobilePDFConfiguration = .letter,
        remoteImageCache: RemoteImageCache? = nil
    ) {
        self.configuration = configuration
        self.remoteImageCache = remoteImageCache
    }

    public func pdfData(for document: MarkdownDocument) async throws -> Data {
        let configuration = configuration
        let remoteImageCache = remoteImageCache
        let task = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            let attributed = try MobilePrintRenderer(
                configuration: configuration,
                remoteImageCache: remoteImageCache
            ).render(document: document)
            try Task.checkCancellation()
            return try Self(configuration: configuration).render(
                attributed,
                title: document.title
            )
        }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private func render(_ attributed: NSAttributedString, title: String) throws -> Data {
        let textStorage = NSTextStorage(attributedString: attributed)
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)
        var containers: [NSTextContainer] = []
        var coveredGlyphs = 0
        let groups = paginationGroups(in: textStorage, using: layoutManager)
        let navigation = Navigation(in: textStorage)

        repeat {
            try Task.checkCancellation()
            let container = makeContainer(height: configuration.contentHeight)
            layoutManager.addTextContainer(container)
            layoutManager.ensureLayout(for: container)
            containers.append(container)
            let nextCovered = adjustPageBoundary(
                for: container, manager: layoutManager, groups: groups, pageStart: coveredGlyphs
            )
            if nextCovered <= coveredGlyphs && layoutManager.numberOfGlyphs > coveredGlyphs {
                throw MobilePDFExporterError.renderingFailed
            }
            coveredGlyphs = nextCovered
        } while coveredGlyphs < layoutManager.numberOfGlyphs

        if containers.isEmpty {
            let container = makeContainer(height: configuration.contentHeight)
            layoutManager.addTextContainer(container)
            containers.append(container)
        }

        let outline = documentOutline(in: textStorage, using: layoutManager,
                                      containers: containers, headings: navigation.headings)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextCreator as String: "Markdown Printer",
            kCGPDFContextTitle as String: title
        ]
        let bounds = CGRect(origin: .zero, size: configuration.pageSize)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)
        var wasCancelled = false
        let data = renderer.pdfData { context in
            for (pageIndex, container) in containers.enumerated() {
                if Task.isCancelled {
                    wasCancelled = true
                    return
                }
                context.beginPage()
                UIColor.white.setFill()
                context.fill(bounds)
                let glyphRange = layoutManager.glyphRange(for: container)
                let characterRange = layoutManager.characterRange(
                    forGlyphRange: glyphRange,
                    actualGlyphRange: nil
                )
                drawDecorations(
                    textStorage: textStorage,
                    layoutManager: layoutManager,
                    container: container,
                    characterRange: characterRange,
                    in: context
                )
                let origin = CGPoint(x: configuration.margins.left, y: configuration.margins.top)
                layoutManager.drawBackground(forGlyphRange: glyphRange, at: origin)
                layoutManager.drawGlyphs(forGlyphRange: glyphRange, at: origin)
                addDestinationsAndLinks(
                    textStorage: textStorage,
                    layoutManager: layoutManager,
                    container: container,
                    characterRange: characterRange,
                    navigation: navigation,
                    in: context
                )
                drawPageNumber(pageIndex + 1, in: context)
            }
            if let outline { CGPDFContextSetOutline(context.cgContext, outline) }
        }
        if wasCancelled { throw CancellationError() }
        guard !data.isEmpty else { throw MobilePDFExporterError.renderingFailed }
        return data
    }

    private struct Navigation {
        var headings: [(anchor: String, range: NSRange)] = []
        var sectionAnchors = Set<String>()
        var footnoteDefinitions: [String: NSRange] = [:]
        var firstFootnoteReferences: [String: NSRange] = [:]

        init(in text: NSAttributedString) {
            let entire = NSRange(location: 0, length: text.length)
            text.enumerateAttribute(.markdownSectionAnchor, in: entire) { value, range, _ in
                guard let anchor = value as? String else { return }
                headings.append((anchor, range))
                sectionAnchors.insert(anchor)
            }
            text.enumerateAttribute(.mobileFootnoteDefinition, in: entire) { value, range, _ in
                guard let label = value as? String else { return }
                footnoteDefinitions[label] = NSRange(location: range.location, length: 1)
            }
            text.enumerateAttribute(.mobileFootnoteReference, in: entire) { value, range, _ in
                guard let label = value as? String, firstFootnoteReferences[label] == nil else { return }
                firstFootnoteReferences[label] = range
            }
        }
    }

    private struct PaginationGroup {
        let glyphs: NSRange
        let isTableOpening: Bool
    }

    private func paginationGroups(in text: NSAttributedString, using manager: NSLayoutManager) -> [PaginationGroup] {
        let entire = NSRange(location: 0, length: text.length)
        var groups: [PaginationGroup] = []
        for key: NSAttributedString.Key in [.mobileTableOpening, .mobileFigureGroup] {
            text.enumerateAttribute(key, in: entire) { value, range, _ in
                guard value != nil else { return }
                let measured = NSTextStorage(attributedString: text.attributedSubstring(from: range))
                let measureManager = NSLayoutManager()
                let measureContainer = makeContainer(height: configuration.contentHeight)
                measured.addLayoutManager(measureManager)
                measureManager.addTextContainer(measureContainer)
                measureManager.ensureLayout(for: measureContainer)
                // Oversized groups flow normally rather than wasting a page or losing content.
                guard NSMaxRange(measureManager.glyphRange(for: measureContainer)) == measureManager.numberOfGlyphs else { return }
                let glyphRange = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
                if glyphRange.length > 0 {
                    groups.append(PaginationGroup(glyphs: glyphRange, isTableOpening: key == .mobileTableOpening))
                }
            }
        }
        return groups.sorted { $0.glyphs.location < $1.glyphs.location }
    }

    private func makeContainer(height: CGFloat) -> NSTextContainer {
        let container = NSTextContainer(size: CGSize(width: configuration.contentWidth, height: height))
        container.lineFragmentPadding = 0
        return container
    }

    private func adjustPageBoundary(
        for container: NSTextContainer, manager: NSLayoutManager, groups: [PaginationGroup], pageStart: Int
    ) -> Int {
        var currentEnd = NSMaxRange(manager.glyphRange(for: container))
        // If the opening already starts this page, header + first row wins over
        // an overlapping image + caption pair that would strand the header.
        let protectedEnd = groups.first {
            $0.isTableOpening && $0.glyphs.location == pageStart && NSMaxRange($0.glyphs) <= currentEnd
        }.map { NSMaxRange($0.glyphs) } ?? pageStart
        while let group = groups.first(where: {
            let glyphs = $0.glyphs
            return glyphs.location > pageStart && glyphs.location >= protectedEnd
                && glyphs.location < currentEnd && NSMaxRange(glyphs) > currentEnd
        })?.glyphs {
            let line = manager.lineFragmentRect(forGlyphAt: group.location, effectiveRange: nil)
            let oldSize = container.size
            let newHeight = line.minY - 0.25
            guard newHeight > 0, newHeight < oldSize.height else { break }
            container.size.height = newHeight
            manager.ensureLayout(for: container)
            let adjustedEnd = NSMaxRange(manager.glyphRange(for: container))
            guard adjustedEnd > pageStart, adjustedEnd >= protectedEnd, adjustedEnd < currentEnd else {
                container.size = oldSize
                manager.ensureLayout(for: container)
                break
            }
            currentEnd = adjustedEnd
        }
        return currentEnd
    }

    private func documentOutline(
        in text: NSAttributedString, using manager: NSLayoutManager,
        containers: [NSTextContainer], headings: [(anchor: String, range: NSRange)]
    ) -> CFDictionary? {
        let root = NSMutableDictionary()
        var parents: [(level: Int, item: NSMutableDictionary)] = [(0, root)]
        for (_, range) in headings {
            guard let level = text.attribute(.mobileHeadingLevel, at: range.location, effectiveRange: nil) as? Int,
                  (1...6).contains(level),
                  let title = text.attribute(.mobileHeadingTitle, at: range.location, effectiveRange: nil) as? String,
                  !title.isEmpty else { continue }
            let glyph = manager.glyphIndexForCharacter(at: range.location)
            guard let container = manager.textContainer(forGlyphAt: glyph, effectiveRange: nil),
                  let pageIndex = containers.firstIndex(where: { $0 === container }) else { continue }
            let target = annotationRect(forCharacterRange: range, layoutManager: manager, container: container)
            guard !target.isNull else { continue }
            while parents.last!.level >= level { parents.removeLast() }
            let destination = CGRect(
                x: target.minX, y: configuration.pageSize.height - target.minY, width: 0, height: 0
            )
            let entry: NSMutableDictionary = [
                kCGPDFOutlineTitle: title,
                kCGPDFOutlineDestination: pageIndex + 1,
                kCGPDFOutlineDestinationRect: destination.dictionaryRepresentation
            ]
            let parent = parents.last!.item
            let children = parent[kCGPDFOutlineChildren] as? NSMutableArray ?? NSMutableArray()
            children.add(entry)
            parent[kCGPDFOutlineChildren] = children
            parents.append((level, entry))
        }
        return root.count == 0 ? nil : root as CFDictionary
    }

    private func drawDecorations(
        textStorage: NSTextStorage,
        layoutManager: NSLayoutManager,
        container: NSTextContainer,
        characterRange: NSRange,
        in context: UIGraphicsPDFRendererContext
    ) {
        textStorage.enumerateAttribute(
            .mobileQuote,
            in: characterRange,
            options: []
        ) { value, range, _ in
            guard value != nil else { return }
            let rect = decorationRect(
                forCharacterRange: range,
                layoutManager: layoutManager,
                container: container
            )
            guard !rect.isNull else { return }
            let x = configuration.margins.left + max(2, rect.minX - 12)
            let quoteRect = CGRect(
                x: x,
                y: configuration.margins.top + rect.minY,
                width: 2,
                height: rect.height
            )
            UIColor.systemGray3.setFill()
            context.fill(quoteRect)
        }

        textStorage.enumerateAttribute(
            .mobileThematicBreak,
            in: characterRange,
            options: []
        ) { value, range, _ in
            guard value != nil else { return }
            let rect = decorationRect(
                forCharacterRange: range,
                layoutManager: layoutManager,
                container: container
            )
            guard !rect.isNull else { return }
            let y = configuration.margins.top + rect.midY
            let rule = UIBezierPath()
            rule.move(to: CGPoint(x: configuration.margins.left, y: y))
            rule.addLine(
                to: CGPoint(
                    x: configuration.margins.left + configuration.contentWidth,
                    y: y
                )
            )
            UIColor(white: 0.72, alpha: 1).setStroke()
            rule.lineWidth = 0.5
            rule.stroke()
        }

        textStorage.enumerateAttribute(
            .mobileTableRow,
            in: characterRange,
            options: []
        ) { value, range, _ in
            guard let row = value as? MobileTableRowDecoration, !row.columnWidths.isEmpty else { return }
            let rect = decorationRect(
                forCharacterRange: range,
                layoutManager: layoutManager,
                container: container
            )
            guard !rect.isNull else { return }
            let rowRect = CGRect(
                x: configuration.margins.left,
                y: configuration.margins.top + rect.minY,
                width: configuration.contentWidth,
                height: max(12, rect.height)
            )
            if row.isHeader {
                UIColor(white: 0.94, alpha: 1).setFill()
                context.fill(rowRect)
            }
            UIColor(white: 0.72, alpha: 1).setStroke()
            let path = UIBezierPath(rect: rowRect)
            path.lineWidth = 0.5
            path.stroke()
            var x = rowRect.minX
            for columnWidth in row.columnWidths.dropLast() {
                x += columnWidth
                let divider = UIBezierPath()
                divider.move(to: CGPoint(x: x, y: rowRect.minY))
                divider.addLine(to: CGPoint(x: x, y: rowRect.maxY))
                divider.lineWidth = 0.5
                divider.stroke()
            }
        }
    }

    private func addDestinationsAndLinks(
        textStorage: NSTextStorage,
        layoutManager: NSLayoutManager,
        container: NSTextContainer,
        characterRange: NSRange,
        navigation: Navigation,
        in context: UIGraphicsPDFRendererContext
    ) {
        for (anchor, range) in navigation.headings where NSLocationInRange(range.location, characterRange) {
            let rect = annotationRect(forCharacterRange: range, layoutManager: layoutManager, container: container)
            if !rect.isNull {
                context.addDestination(withName: "section-\(anchor)", at: CGPoint(x: rect.minX, y: rect.minY))
            }
        }
        for (label, range) in navigation.firstFootnoteReferences where NSLocationInRange(range.location, characterRange) {
            let rect = annotationRect(forCharacterRange: range, layoutManager: layoutManager, container: container)
            if !rect.isNull {
                context.addDestination(withName: "footnote-reference-\(label)", at: CGPoint(x: rect.minX, y: rect.minY))
            }
        }
        textStorage.enumerateAttribute(.markdownSectionReference, in: characterRange) { value, range, _ in
            guard let anchor = value as? String, navigation.sectionAnchors.contains(anchor) else { return }
            let glyphs = layoutManager.glyphRange(forCharacterRange: NSIntersectionRange(range, characterRange), actualCharacterRange: nil)
            layoutManager.enumerateLineFragments(forGlyphRange: glyphs) { _, _, _, lineGlyphs, _ in
                let visible = NSIntersectionRange(glyphs, lineGlyphs)
                guard visible.length > 0 else { return }
                let characters = layoutManager.characterRange(forGlyphRange: visible, actualGlyphRange: nil)
                let rect = annotationRect(forCharacterRange: characters, layoutManager: layoutManager, container: container)
                context.setDestinationWithName("section-\(anchor)", for: rect)
            }
        }
        for (label, range) in navigation.footnoteDefinitions where NSLocationInRange(range.location, characterRange) {
            let rect = annotationRect(forCharacterRange: range, layoutManager: layoutManager, container: container)
            if !rect.isNull {
                context.addDestination(withName: "footnote-definition-\(label)", at: CGPoint(x: rect.minX, y: rect.minY))
            }
        }

        textStorage.enumerateAttribute(
            .link,
            in: characterRange,
            options: [.longestEffectiveRangeNotRequired]
        ) { value, range, _ in
            let rect = annotationRect(
                forCharacterRange: range,
                layoutManager: layoutManager,
                container: container
            )
            guard !rect.isNull else { return }
            switch MobileFootnoteLink.target(from: value as Any) {
            case let .definition(label)?:
                if navigation.footnoteDefinitions[label] != nil {
                    context.setDestinationWithName("footnote-definition-\(label)", for: rect)
                }
            case let .reference(label)?:
                if navigation.firstFootnoteReferences[label] != nil {
                    context.setDestinationWithName("footnote-reference-\(label)", for: rect)
                }
            case nil:
                if let url = value as? URL ?? (value as? String).flatMap(URL.init(string:)) {
                    context.setURL(url, for: rect)
                }
            }
        }
    }

    private func annotationRect(
        forCharacterRange range: NSRange,
        layoutManager: NSLayoutManager,
        container: NSTextContainer
    ) -> CGRect {
        let intersection = NSIntersectionRange(
            range,
            layoutManager.characterRange(forGlyphRange: layoutManager.glyphRange(for: container), actualGlyphRange: nil)
        )
        guard intersection.length > 0 else { return .null }
        let glyphRange = layoutManager.glyphRange(forCharacterRange: intersection, actualCharacterRange: nil)
        let rect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: container)
        return rect.offsetBy(dx: configuration.margins.left, dy: configuration.margins.top)
            .insetBy(dx: -1, dy: -1)
    }

    private func decorationRect(
        forCharacterRange range: NSRange,
        layoutManager: NSLayoutManager,
        container: NSTextContainer
    ) -> CGRect {
        let pageCharacters = layoutManager.characterRange(
            forGlyphRange: layoutManager.glyphRange(for: container),
            actualGlyphRange: nil
        )
        let intersection = NSIntersectionRange(range, pageCharacters)
        guard intersection.length > 0 else { return .null }
        let glyphRange = layoutManager.glyphRange(forCharacterRange: intersection, actualCharacterRange: nil)
        return layoutManager.boundingRect(forGlyphRange: glyphRange, in: container)
    }

    private func drawPageNumber(_ pageNumber: Int, in context: UIGraphicsPDFRendererContext) {
        let value = "\(pageNumber)"
        let font = UIFont(name: "AvenirNext-Regular", size: 8) ?? UIFont.systemFont(ofSize: 8)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(white: 0.45, alpha: 1)
        ]
        let size = value.size(withAttributes: attributes)
        value.draw(
            at: CGPoint(
                x: (configuration.pageSize.width - size.width) / 2,
                y: configuration.pageSize.height - configuration.margins.bottom + 22
            ),
            withAttributes: attributes
        )
    }
}
#endif

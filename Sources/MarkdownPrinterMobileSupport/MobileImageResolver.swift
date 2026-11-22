#if canImport(UIKit)
import Foundation
import MarkdownPrinterCore
import UIKit

public enum MobileImagePlaceholderReason: String, Equatable, Sendable {
    case remote
    case missing
    case corrupt
    case inaccessible

    public var message: String {
        switch self {
        case .remote: return "Remote image not loaded"
        case .missing: return "Image not found"
        case .corrupt: return "Image could not be displayed"
        case .inaccessible: return "Image unavailable from this file provider"
        }
    }
}

public enum MobileImageResolution: Equatable, Sendable {
    case local(URL)
    case placeholder(MobileImagePlaceholderReason)
}

public struct MobileImageResolver: Sendable {
    public let remoteImageCache: RemoteImageCache?

    public init(remoteImageCache: RemoteImageCache? = nil) {
        self.remoteImageCache = remoteImageCache
    }

    public func resolve(source: String, relativeTo baseURL: URL?) -> MobileImageResolution {
        if RemoteImageReference.remoteURL(from: source) != nil {
            guard let cachedURL = remoteImageCache?.cachedFileURL(for: source) else {
                return .placeholder(.remote)
            }
            return .local(cachedURL)
        }
        guard let url = Self.localURL(for: source, relativeTo: baseURL) else {
            if let scheme = URL(string: source.removingPercentEncoding ?? source)?.scheme,
               scheme.lowercased() != "file" {
                return .placeholder(.remote)
            }
            return .placeholder(.missing)
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            return .placeholder(.missing)
        }
        guard let data = try? Data(contentsOf: url, options: [.mappedIfSafe]) else {
            return .placeholder(.inaccessible)
        }
        guard UIImage(data: data) != nil else { return .placeholder(.corrupt) }
        return .local(url)
    }

    static func localURL(for source: String, relativeTo baseURL: URL?) -> URL? {
        let decoded = source.removingPercentEncoding ?? source
        if let candidate = URL(string: decoded), let scheme = candidate.scheme?.lowercased() {
            return scheme == "file" ? candidate.standardizedFileURL : nil
        }
        guard let baseURL else { return nil }
        return URL(fileURLWithPath: decoded, relativeTo: baseURL).standardizedFileURL
    }

    static func localURLs(in document: MarkdownDocument) -> Set<URL> {
        let baseURL = document.sourceURL?.deletingLastPathComponent()
        var urls = Set<URL>()
        func collect(_ source: String) {
            if let url = localURL(for: source, relativeTo: baseURL) { urls.insert(url) }
        }
        func collectHTML(_ source: String) {
            if let image = HTMLImageReference(html: source) { collect(image.source) }
        }
        func visitNodes(_ nodes: [InlineNode]) {
            for node in nodes {
                switch node {
                case let .image(_, source, _): collect(source)
                case let .rawHTML(source): collectHTML(source)
                case let .emphasis(children), let .strong(children), let .underline(children),
                     let .strikethrough(children), let .link(children, _, _):
                    visitNodes(children)
                case .text, .code, .footnoteReference, .softBreak, .hardBreak:
                    break
                }
            }
        }
        func visitBlocks(_ blocks: [MarkdownBlock]) {
            for block in blocks {
                switch block {
                case let .heading(_, nodes), let .paragraph(nodes), let .footnoteDefinition(_, nodes):
                    visitNodes(nodes)
                case let .blockquote(children): visitBlocks(children)
                case let .list(items, _, _, _):
                    for item in items { visitBlocks(item.blocks) }
                case let .rawHTML(source): collectHTML(source)
                case let .table(headers, _, rows):
                    for cell in headers { visitNodes(cell) }
                    for row in rows { for cell in row { visitNodes(cell) } }
                case .codeBlock, .thematicBreak:
                    break
                }
            }
        }
        visitBlocks(document.blocks)
        return urls
    }
}
#endif

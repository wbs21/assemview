import Foundation
import WebKit

/// Serves the bundled Three.js viewer over a custom scheme.
///
/// Loading Vite's ES-module output from `file://` is blocked by WKWebView's
/// module/CORS rules. A custom scheme gives the viewer a proper origin and
/// also becomes the transport for native mesh files later.
final class ViewerSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "assemview"
    static let host = "viewer"

    private let bundleRoot: URL?
    private let meshRoot: URL?

    override init() {
        bundleRoot = Bundle.main.resourceURL?.appendingPathComponent("viewer", isDirectory: true)
        meshRoot = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("Kernel/Meshes", isDirectory: true)
        super.init()
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let requestURL = urlSchemeTask.request.url else {
            fail(urlSchemeTask, code: .badURL)
            return
        }

        guard var relativePath = requestURL.path.removingPercentEncoding else {
            fail(urlSchemeTask, code: .badURL)
            return
        }
        if relativePath.isEmpty || relativePath == "/" {
            relativePath = "/index.html"
        }
        if relativePath.hasPrefix("/") {
            relativePath.removeFirst()
        }

        let isMesh = relativePath.hasPrefix("mesh/")
        if isMesh {
            relativePath.removeFirst("mesh/".count)
        }

        guard let root = isMesh ? meshRoot : bundleRoot else {
            fail(urlSchemeTask, code: .fileDoesNotExist)
            return
        }

        let fileURL = root.appendingPathComponent(relativePath).standardizedFileURL
        let rootPath = root.standardizedFileURL.path
        guard fileURL.path == rootPath || fileURL.path.hasPrefix(rootPath + "/") else {
            fail(urlSchemeTask, code: .noPermissionsToReadFile)
            return
        }

        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            #if DEBUG
            NSLog("[AssemView] mesh/bundle missing: %@ (%@)", fileURL.path, error.localizedDescription)
            #endif
            fail(urlSchemeTask, code: .fileDoesNotExist)
            return
        }
        #if DEBUG
        if isMesh {
            NSLog("[AssemView] serving mesh: %@ (%d bytes)", fileURL.lastPathComponent, data.count)
        }
        #endif

        let mimeType = Self.mimeType(for: fileURL.pathExtension)
        let response = HTTPURLResponse(
            url: requestURL,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": mimeType,
                "Content-Length": String(data.count),
                "Access-Control-Allow-Origin": "*",
                "Cache-Control": "no-store",
            ]
        ) ?? URLResponse(
            url: requestURL,
            mimeType: mimeType,
            expectedContentLength: data.count,
            textEncodingName: Self.isText(fileURL.pathExtension) ? "utf-8" : nil
        )
        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        // Reads are short and synchronous; nothing to cancel.
    }

    private func fail(_ task: any WKURLSchemeTask, code: URLError.Code) {
        task.didFailWithError(URLError(code))
    }

    private static func isText(_ extensionName: String) -> Bool {
        switch extensionName.lowercased() {
        case "html", "js", "mjs", "css", "json", "svg", "txt", "map":
            true
        default:
            false
        }
    }

    private static func mimeType(for extensionName: String) -> String {
        switch extensionName.lowercased() {
        case "html", "htm": "text/html"
        case "js", "mjs": "text/javascript"
        case "css": "text/css"
        case "json", "map": "application/json"
        case "wasm": "application/wasm"
        case "svg": "image/svg+xml"
        case "png": "image/png"
        case "jpg", "jpeg": "image/jpeg"
        case "webp": "image/webp"
        case "woff": "font/woff"
        case "woff2": "font/woff2"
        case "ttf": "font/ttf"
        default: "application/octet-stream"
        }
    }
}

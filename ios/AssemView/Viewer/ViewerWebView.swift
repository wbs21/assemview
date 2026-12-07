import SwiftUI
import WebKit

struct ViewerWebView: UIViewRepresentable {
    let bridge: ViewerBridge
    let onMessage: ([String: Any]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(bridge: bridge, onMessage: onMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.userContentController.add(context.coordinator, name: "assemview")

        let language = Bundle.main.preferredLocalizations.first ?? "en"
        let localeScript = WKUserScript(
            source: "window.__ASSEMVIEW_LOCALE__ = '\(language)';",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(localeScript)

        let errorScript = WKUserScript(
            source: """
            (function () {
              function report(message) {
                try {
                  window.webkit.messageHandlers.assemview.postMessage({ type: 'error', message: String(message) });
                } catch (e) {}
              }
              window.addEventListener('error', function (event) {
                report((event.message || 'Script error') + ' @ ' + (event.filename || '') + ':' + (event.lineno || 0));
              });
              window.addEventListener('unhandledrejection', function (event) {
                var reason = event.reason;
                report(reason && reason.stack ? reason.stack : reason);
              });
            })();
            """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(errorScript)

        let schemeHandler = ViewerSchemeHandler()
        configuration.setURLSchemeHandler(schemeHandler, forURLScheme: ViewerSchemeHandler.scheme)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.allowsLinkPreview = false

        #if DEBUG
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }
        #endif

        context.coordinator.webView = webView
        context.coordinator.schemeHandler = schemeHandler
        bridge.attach { [weak webView] script, completion in
            guard let webView else {
                completion()
                return
            }
            webView.evaluateJavaScript(script) { _, error in
                if let error {
                    NSLog("[AssemView] viewer command failed: %@", error.localizedDescription)
                }
                completion()
            }
        }
        bridge.attachSnapshot { [weak webView] completion in
            guard let webView else {
                completion(nil)
                return
            }
            let configuration = WKSnapshotConfiguration()
            configuration.rect = webView.bounds
            webView.takeSnapshot(with: configuration) { image, error in
                if let error {
                    NSLog("[AssemView] snapshot failed: %@", error.localizedDescription)
                }
                completion(image)
            }
        }

        loadViewer(in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "assemview")
        coordinator.bridge.attachSnapshot(nil)
        coordinator.bridge.detach()
    }

    private func loadViewer(in webView: WKWebView) {
        guard let url = URL(string: "\(ViewerSchemeHandler.scheme)://\(ViewerSchemeHandler.host)/index.html") else {
            webView.loadHTMLString(Self.fallbackHTML, baseURL: nil)
            return
        }
        webView.load(URLRequest(url: url))
    }

    private static var fallbackHTML: String {
        let isChinese = (Bundle.main.preferredLocalizations.first ?? "en").hasPrefix("zh")
        let title = isChinese ? "3D 视口未打包" : "3D viewport is not bundled"
        let body = isChinese
            ? "请先在 viewer/ 目录运行构建脚本，然后重新构建 iOS App。"
            : "Run the viewer build script, then rebuild the iOS app."
        return """
        <!doctype html>
        <html lang="\(isChinese ? "zh-Hans" : "en")">
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
          <style>
            html,body{height:100%;margin:0;background:radial-gradient(circle at 50% 48%,#34465c 0%,#202c3b 42%,#101722 100%);color:#e8edf5;font:15px -apple-system}
            .wrap{height:100%;display:flex;align-items:center;justify-content:center;padding:32px;text-align:center}
            .card{max-width:420px;border:1px solid #2a3442;border-radius:20px;padding:24px;background:#12171f}
            h1{font-size:18px;margin:0 0 10px}
            p{color:#8d98a8;line-height:1.6;margin:0}
          </style>
        </head>
        <body>
          <div class="wrap">
            <div class="card">
              <h1>\(title)</h1>
              <p>\(body)</p>
            </div>
          </div>
        </body>
        </html>
        """
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler {
        let bridge: ViewerBridge
        let onMessage: ([String: Any]) -> Void
        weak var webView: WKWebView?
        var schemeHandler: ViewerSchemeHandler?

        init(bridge: ViewerBridge, onMessage: @escaping ([String: Any]) -> Void) {
            self.bridge = bridge
            self.onMessage = onMessage
        }

        nonisolated func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            MainActor.assumeIsolated {
                guard message.name == "assemview",
                      let body = message.body as? [String: Any] else { return }
                self.onMessage(body)
            }
        }

    }
}

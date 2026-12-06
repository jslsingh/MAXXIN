import SwiftUI
import WebKit
import WidgetKit

@main
struct DropsApp: App {
    var body: some Scene {
        WindowGroup {
            DropsWeb()
                .ignoresSafeArea()
                .background(Color.black)
                .preferredColorScheme(.dark)
        }
    }
}

/// Hosts the drops web app (Web/index.html, bundled offline) and bridges habits to the widgets.
struct DropsWeb: UIViewRepresentable {
    func makeCoordinator() -> Bridge { Bridge() }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(context.coordinator, name: "drops")
        cfg.allowsInlineMediaPlayback = true
        cfg.websiteDataStore = .default()               // keeps localStorage between launches

        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.bounces = false
        web.navigationDelegate = context.coordinator
        context.coordinator.web = web

        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Bridge.appBecameActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

final class Bridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    weak var web: WKWebView?

    /// The page sends a snapshot every time it saves. Store it and refresh the widgets.
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "drops",
              let body = message.body as? String,
              let data = body.data(using: .utf8),
              let snap = try? JSONDecoder().decode(WSnapshot.self, from: data) else { return }
        HabitStore.save(snap)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { sendWidgetTicks() }

    @objc func appBecameActive() { sendWidgetTicks() }

    /// Ticks made on the widget while the app was closed get applied to the page.
    private func sendWidgetTicks() {
        let pending = HabitStore.takePending()
        guard !pending.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: pending),
              let json = String(data: data, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.dropsWidgetSync && window.dropsWidgetSync(\(json))")
    }

    /// Links in drops (bios, thoughts) open in Safari instead of inside the app.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = action.request.url, ["http", "https"].contains(url.scheme ?? ""), action.navigationType == .linkActivated {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        } else {
            decisionHandler(.allow)
        }
    }
}

//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import SwiftUI
import WebKit

/// Renders an HTML document, with scripting disabled.
///
/// Feed content is written by whoever runs the publisher, so it is treated as
/// untrusted: no JavaScript, no navigation away from the loaded document, and
/// every link handed to the browser instead.
///
/// `NSViewRepresentable` and `UIViewRepresentable` have the same shape but no
/// common protocol, so the conformance is the only part that is written twice.
/// Everything that could be wrong — the configuration, the reload guard, the
/// navigation policy — is written once below.
struct ArticleWebView {

    let html: String
    let baseURL: URL?
    let onNavigate: (URL) -> Void

    fileprivate func makeWebView(coordinator: Coordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = coordinator
        webView.allowsBackForwardNavigationGestures = false

        // The reader draws its own background behind the document so that the
        // page can be transparent and inherit the app's material.
        #if os(macOS)
        webView.setValue(false, forKey: "drawsBackground")
        #else
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        #endif

        return webView
    }

    fileprivate func update(_ webView: WKWebView, coordinator: Coordinator) {
        coordinator.onNavigate = onNavigate

        // Reloading identical HTML would throw away the scroll position on
        // every unrelated state change.
        guard coordinator.loadedHTML != html else { return }
        coordinator.loadedHTML = html
        webView.loadHTMLString(html, baseURL: baseURL)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onNavigate: onNavigate)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {

        var onNavigate: (URL) -> Void
        var loadedHTML: String?

        init(onNavigate: @escaping (URL) -> Void) {
            self.onNavigate = onNavigate
        }

        /// Decides what to do with a navigation.
        ///
        /// - Note: The `async` form of this delegate method rather than the
        ///   completion-handler one. WebKit declares that handler as
        ///   `@MainActor`, and a version without the annotation only *nearly*
        ///   matches the protocol — so it is never called, and every link opens
        ///   inside the reader instead of in the browser.
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            // The initial `loadHTMLString` is the only navigation allowed.
            guard navigationAction.navigationType != .other else {
                return .allow
            }

            if let url = navigationAction.request.url {
                onNavigate(url)
            }
            return .cancel
        }
    }
}

#if os(macOS)
extension ArticleWebView: NSViewRepresentable {

    func makeNSView(context: Context) -> WKWebView {
        makeWebView(coordinator: context.coordinator)
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        update(webView, coordinator: context.coordinator)
    }
}
#else
extension ArticleWebView: UIViewRepresentable {

    func makeUIView(context: Context) -> WKWebView {
        makeWebView(coordinator: context.coordinator)
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        update(webView, coordinator: context.coordinator)
    }
}
#endif

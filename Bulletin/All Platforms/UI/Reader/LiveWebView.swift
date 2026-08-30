//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import SwiftUI
import WebKit

/// The page as the publisher made it.
///
/// The last resort, for paywalls, interactive pieces, and anything both
/// extractors mangle. Scripting is on because the point is that this is the
/// real page — which is exactly why it is opt-in per feed rather than a default.
struct LiveWebView {

    let url: URL

    fileprivate func makeWebView() -> WKWebView {
        let webView = WKWebView()
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    fileprivate func update(_ webView: WKWebView, coordinator: Coordinator) {
        guard coordinator.loadedURL != url else { return }
        coordinator.loadedURL = url
        webView.load(URLRequest(url: url))
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var loadedURL: URL?
    }
}

#if os(macOS)
extension LiveWebView: NSViewRepresentable {

    func makeNSView(context: Context) -> WKWebView { makeWebView() }

    func updateNSView(_ webView: WKWebView, context: Context) {
        update(webView, coordinator: context.coordinator)
    }
}
#else
extension LiveWebView: UIViewRepresentable {

    func makeUIView(context: Context) -> WKWebView { makeWebView() }

    func updateUIView(_ webView: WKWebView, context: Context) {
        update(webView, coordinator: context.coordinator)
    }
}
#endif

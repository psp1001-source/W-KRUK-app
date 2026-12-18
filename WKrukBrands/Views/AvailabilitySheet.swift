import SwiftUI
import WebKit

/// Opens a model's page on wkruk.pl inside the app and presses W.KRUK's own
/// "Sprawdź dostępność w salonie" button once, as the user would. The page loads
/// and shows salon availability itself; the app reads nothing from it and stores nothing.
struct AvailabilitySheet: View {
    let model: ProductModel
    let brandName: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            Group {
                if let url = model.url {
                    AvailabilityWebView(url: url, isLoading: $isLoading)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    ContentUnavailableView("Brak adresu modelu", systemImage: "exclamationmark.triangle")
                }
            }
            .overlay(alignment: .top) {
                if isLoading {
                    ProgressView()
                        .tint(Theme.accent)
                        .padding(10)
                        .background(Capsule().fill(Theme.base).shadow(color: .black.opacity(0.1), radius: 6, y: 2))
                        .padding(.top, 8)
                }
            }
            .navigationTitle("\(brandName) \(model.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zamknij") { dismiss() }
                        .tint(Theme.accentDark)
                }
                ToolbarItem(placement: .primaryAction) {
                    if let url = model.url {
                        Button { openURL(url) } label: { Image(systemName: "safari") }
                            .tint(Theme.accentDark)
                            .accessibilityLabel("Otwórz w Safari")
                    }
                }
            }
        }
    }
}

struct AvailabilityWebView: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool

    /// Waits up to 20 s for W.KRUK's button (it appears once the page has loaded the
    /// salon list), clicks it once, or shows a short note when there is none.
    static let autoClickScript = #"""
    (() => {
      if (window.__wkmAvailability) return;
      window.__wkmAvailability = true;
      const label = /dostępność\s+w\s+salon/i;
      const deadline = Date.now() + 20000;
      const note = () => {
        const n = document.createElement('div');
        n.setAttribute('role', 'status');
        n.style.cssText = 'position:fixed;left:12px;right:12px;bottom:24px;z-index:2147483647;' +
          'padding:14px 40px 14px 16px;border-radius:16px;background:#fdf2f6;color:#1f1a1d;' +
          'font:15px/1.45 -apple-system,system-ui,sans-serif;border:1px solid rgba(212,93,135,.35);' +
          'box-shadow:0 12px 34px -12px rgba(178,63,105,.45)';
        n.textContent = 'Na tej stronie nie ma przycisku „Sprawdź dostępność w salonie” — ten model może być niedostępny w salonach albo strona W.KRUK się zmieniła.';
        const x = document.createElement('button');
        x.textContent = '×';
        x.setAttribute('aria-label', 'Zamknij');
        x.style.cssText = 'position:absolute;right:8px;top:6px;border:0;background:none;font-size:24px;color:#b23f69';
        x.onclick = () => n.remove();
        n.appendChild(x);
        document.body.appendChild(n);
      };
      const tick = () => {
        const btn = [...document.querySelectorAll('button')]
          .find((b) => label.test(b.innerText || b.textContent || '') && b.offsetParent !== null);
        if (btn) {
          btn.scrollIntoView({ block: 'center' });
          btn.click();
          return;
        }
        if (Date.now() > deadline) return note();
        setTimeout(tick, 300);
      };
      tick();
    })();
    """#

    func makeCoordinator() -> Coordinator { Coordinator(isLoading: $isLoading) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()  // keeps the cookie choice between visits
        let script = WKUserScript(source: Self.autoClickScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        config.userContentController.addUserScript(script)
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        @Binding var isLoading: Bool
        init(isLoading: Binding<Bool>) { _isLoading = isLoading }

        private static func isWKruk(_ url: URL?) -> Bool {
            guard let host = url?.host?.lowercased() else { return false }
            return host == "wkruk.pl" || host.hasSuffix(".wkruk.pl")
        }

        /// Stays on wkruk.pl; links elsewhere (and tel:/mailto:) open outside the app.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let url = action.request.url
            if action.targetFrame?.isMainFrame == false || Self.isWKruk(url) || url?.scheme == "about" {
                decisionHandler(.allow)
                return
            }
            if let url { UIApplication.shared.open(url) }
            decisionHandler(.cancel)
        }

        /// Pop-ups (target="_blank") open outside the app.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url {
                if Self.isWKruk(url) { webView.load(URLRequest(url: url)) } else { UIApplication.shared.open(url) }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { isLoading = true }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { isLoading = false }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { isLoading = false }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { isLoading = false }
    }
}

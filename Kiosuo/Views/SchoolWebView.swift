//
//  SchoolWebView.swift
//  Kiosuo
//
//  The real pwa.kiasuo.ru login lives here. ESIA (Госуслуги) asks for the
//  password on its own page; Kiosuo only watches for the finished session
//  tokens and never sees or stores the password.
//

import SwiftUI
import UIKit
import WebKit

struct SchoolWebView: UIViewRepresentable {
    let store: SchoolSessionStore

    @Binding var isLoading: Bool
    @Binding var progress: Double
    @Binding var loadError: String?
    var reloadSignal: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let controller = WKUserContentController()
        controller.add(context.coordinator, name: Coordinator.messageName)
        controller.addUserScript(
            WKUserScript(
                source: Coordinator.captureScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        configuration.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }

        context.coordinator.observe(webView)
        context.coordinator.load(webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastReloadSignal != reloadSignal {
            context.coordinator.lastReloadSignal = reloadSignal
            webView.reload()
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.configuration.userContentController.removeScriptMessageHandler(forName: Coordinator.messageName)
        coordinator.stopObserving()
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        static let messageName = "kiosuoSchool"
        static let startURL = URL(string: "https://pwa.kiasuo.ru/")!

        var parent: SchoolWebView
        var lastReloadSignal = 0
        private var progressObservation: NSKeyValueObservation?
        private var hasLoadedOnce = false

        init(_ parent: SchoolWebView) {
            self.parent = parent
        }

        func observe(_ webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                let value = webView.estimatedProgress
                Task { @MainActor in
                    self?.parent.progress = value
                }
            }
        }

        func stopObserving() {
            progressObservation?.invalidate()
            progressObservation = nil
        }

        func load(_ webView: WKWebView) {
            guard !hasLoadedOnce else { return }
            hasLoadedOnce = true
            webView.load(URLRequest(url: Self.startURL))
        }

        // MARK: Navigation

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.isLoading = true
            parent.loadError = nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
            parent.progress = 1
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            finishWithError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            finishWithError(error)
        }

        private func finishWithError(_ error: Error) {
            parent.isLoading = false
            let nsError = error as NSError
            guard nsError.code != NSURLErrorCancelled else { return }
            parent.loadError = "не удалось открыть дневник. проверь интернет и попробуй ещё раз."
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = url.scheme?.lowercased() ?? ""
            if ["http", "https", "about", "blob", "data"].contains(scheme) {
                decisionHandler(.allow)
                return
            }

            decisionHandler(.cancel)
            UIApplication.shared.open(url)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        // MARK: Token capture

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == Self.messageName,
                  let body = message.body as? [String: Any] else { return }

            let access = body["accessToken"] as? String
            let refresh = body["refreshToken"] as? String
            let fromStorage = (body["source"] as? String) == "storage"
            Task { @MainActor in
                parent.store.capture(accessToken: access, refreshToken: refresh, fromStorage: fromStorage)
            }
        }

        // The PWA uses axios (XHR), so the callback response is captured by
        // wrapping XMLHttpRequest. fetch is wrapped too for future changes,
        // and localStorage["token"] is a fallback for the access token.
        static let captureScript = #"""
        (function () {
          if (window.__kiosuoSchoolHooked) { return; }
          window.__kiosuoSchoolHooked = true;

          function isPwa() {
            return location.hostname === 'pwa.kiasuo.ru';
          }

          function post(access, refresh, source) {
            try {
              if (!access && !refresh) { return; }
              window.webkit.messageHandlers.kiosuoSchool.postMessage({
                accessToken: access || null,
                refreshToken: refresh || null,
                source: source || 'callback'
              });
            } catch (e) {}
          }

          function scan(value) {
            if (!value || !isPwa()) { return; }
            if (typeof value === 'string') {
              try { scan(JSON.parse(value)); } catch (e) {}
              return;
            }
            if (Array.isArray(value)) {
              for (var i = 0; i < value.length; i++) { scan(value[i]); }
              return;
            }
            if (typeof value === 'object') {
              var access = value.accessToken || value.access_token || value.token;
              var refresh = value.refreshToken || value.refresh_token;
              if (access || refresh) {
                post(typeof access === 'string' ? access : null,
                     typeof refresh === 'string' ? refresh : null);
              }
              if (value.data) { scan(value.data); }
              if (value.result) { scan(value.result); }
            }
          }

          function isCallback(url) {
            return typeof url === 'string' && url.indexOf('esia_oauth/callback') !== -1;
          }

          var originalFetch = window.fetch;
          if (originalFetch) {
            window.fetch = function (input, init) {
              var url = typeof input === 'string' ? input : (input && input.url);
              var promise = originalFetch.call(this, input, init);
              if (isCallback(url)) {
                promise.then(function (response) {
                  try {
                    response.clone().json().then(scan).catch(function () {});
                  } catch (e) {}
                }).catch(function () {});
              }
              return promise;
            };
          }

          var OriginalXHR = window.XMLHttpRequest;
          if (OriginalXHR) {
            var originalOpen = OriginalXHR.prototype.open;
            var originalSend = OriginalXHR.prototype.send;

            OriginalXHR.prototype.open = function (method, url) {
              this.__kiosuoURL = url;
              return originalOpen.apply(this, arguments);
            };

            OriginalXHR.prototype.send = function () {
              var xhr = this;
              if (isCallback(xhr.__kiosuoURL)) {
                xhr.addEventListener('load', function () {
                  try {
                    if (xhr.responseType === 'json' && xhr.response) {
                      scan(xhr.response);
                    } else {
                      scan(xhr.responseText);
                    }
                  } catch (e) {
                    try { scan(xhr.response); } catch (e2) {}
                  }
                });
              }
              return originalSend.apply(this, arguments);
            };
          }

          var lastToken = null;
          setInterval(function () {
            try {
              if (!isPwa()) { return; }
              var token = localStorage.getItem('token');
              if (token && token !== lastToken) {
                lastToken = token;
                post(token, null, 'storage');
              }
            } catch (e) {}
          }, 1500);
        })();
        """#
    }
}

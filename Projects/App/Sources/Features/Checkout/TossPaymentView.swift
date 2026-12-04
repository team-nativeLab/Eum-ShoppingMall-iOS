import SwiftUI
import UIKit
import WebKit

/// What the Toss payment window needs: values come from `POST /api/v1/orders`.
struct TossPaymentRequest: Identifiable, Equatable {
    let clientKey: String
    let method: CheckoutPaymentMethod
    let orderNo: String
    let orderName: String
    let amount: Int64
    let customerName: String?

    var id: String { orderNo }
}

enum TossPaymentResult: Equatable {
    case success(paymentKey: String, orderNo: String, amount: Int64)
    case failure(code: String, message: String)
}

extension CheckoutPaymentMethod {
    /// `method` value of the Toss Payments v2 `requestPayment` call.
    var tossMethod: String {
        switch self {
        case .creditCard, .simplePayA, .simplePayB: "CARD"
        case .bankTransfer: "TRANSFER"
        case .virtualAccount: "VIRTUAL_ACCOUNT"
        case .mobilePayment: "MOBILE_PHONE"
        }
    }

    /// `paymentMethods[].id` from `GET /api/v1/checkout/options`.
    var serverID: String {
        switch self {
        case .creditCard: "creditCard"
        case .bankTransfer: "bankTransfer"
        case .virtualAccount: "virtualAccount"
        case .mobilePayment: "mobile"
        case .simplePayA: "simplePayA"
        case .simplePayB: "simplePayB"
        }
    }
}

/// Full-screen Toss Payments window (JS SDK v2 in a web view).
/// The success / fail redirects are intercepted in the app and never reach a server.
struct TossPaymentView: View {
    let request: TossPaymentRequest
    let onResult: (TossPaymentResult) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    onResult(.failure(code: "USER_CANCEL", message: "결제를 취소했습니다."))
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(EUMColor.text1SwiftUI)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("결제 닫기")
            }
            .padding(.horizontal, 8)
            .frame(height: 52)
            TossPaymentWebView(request: request, onResult: onResult)
        }
        .background(EUMColor.backgroundSwiftUI.ignoresSafeArea())
    }
}

private struct TossPaymentWebView: UIViewRepresentable {
    static let callbackHost = "eum-app-payment.invalid"
    private static let messageName = "tossPayment"

    let request: TossPaymentRequest
    let onResult: (TossPaymentResult) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(WeakScriptHandler(context.coordinator), name: Self.messageName)
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.loadHTMLString(Self.html(for: request), baseURL: URL(string: "https://\(Self.callbackHost)/"))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: messageName)
    }

    private static func html(for request: TossPaymentRequest) -> String {
        var payment: [String: Any] = [
            "method": request.method.tossMethod,
            "amount": ["currency": "KRW", "value": request.amount],
            "orderId": request.orderNo,
            "orderName": request.orderName,
            "successUrl": "https://\(callbackHost)/success",
            "failUrl": "https://\(callbackHost)/fail"
        ]
        if let customerName = request.customerName, !customerName.isEmpty {
            payment["customerName"] = customerName
        }
        if request.method == .virtualAccount {
            payment["virtualAccount"] = ["validHours": 24]
        }
        let config: [String: Any] = ["clientKey": request.clientKey, "payment": payment]
        let json = (try? JSONSerialization.data(withJSONObject: config))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return """
        <!doctype html>
        <html lang="ko">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <script src="https://js.tosspayments.com/v2/standard"></script>
        </head>
        <body>
        <script>
          (async function () {
            const config = \(json);
            try {
              const toss = TossPayments(config.clientKey);
              const payment = toss.payment({ customerKey: TossPayments.ANONYMOUS });
              await payment.requestPayment(config.payment);
            } catch (error) {
              window.webkit.messageHandlers.\(messageName).postMessage({
                code: (error && error.code) || "PAYMENT_WINDOW_ERROR",
                message: (error && error.message) || "결제창을 열지 못했습니다."
              });
            }
          })();
        </script>
        </body>
        </html>
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        private let onResult: (TossPaymentResult) -> Void
        private var didFinish = false

        init(onResult: @escaping (TossPaymentResult) -> Void) {
            self.onResult = onResult
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            if url.host == TossPaymentWebView.callbackHost, url.path == "/success" || url.path == "/fail" {
                decisionHandler(.cancel)
                handleCallback(url)
                return
            }
            let scheme = url.scheme?.lowercased() ?? ""
            if !["http", "https", "about", "data", "blob", "javascript"].contains(scheme) {
                // Card, bank and easy-pay apps (ispmobile://, kakaotalk:// …) open outside the web view.
                decisionHandler(.cancel)
                UIApplication.shared.open(url)
                return
            }
            decisionHandler(.allow)
        }

        /// Pop-up windows (`window.open`) load in the same web view.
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

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any] else { return }
            finish(.failure(
                code: body["code"] as? String ?? "PAYMENT_WINDOW_ERROR",
                message: body["message"] as? String ?? "결제를 진행하지 못했습니다."
            ))
        }

        private func handleCallback(_ url: URL) {
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
            if url.path == "/success",
               let paymentKey = value("paymentKey"),
               let orderNo = value("orderId"),
               let amount = value("amount").flatMap(Int64.init) {
                finish(.success(paymentKey: paymentKey, orderNo: orderNo, amount: amount))
            } else {
                finish(.failure(
                    code: value("code") ?? "PAYMENT_FAILED",
                    message: value("message") ?? "결제를 진행하지 못했습니다."
                ))
            }
        }

        private func finish(_ result: TossPaymentResult) {
            guard !didFinish else { return }
            didFinish = true
            onResult(result)
        }
    }
}

/// Breaks the retain cycle between `WKUserContentController` and the coordinator.
private final class WeakScriptHandler: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

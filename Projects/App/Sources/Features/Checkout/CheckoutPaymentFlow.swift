import Foundation

/// 주문 생성(`POST /orders`) → 토스 결제창 → 결제 승인(`POST /payments/confirm`) for `CheckoutPaymentView`.
@MainActor
final class CheckoutPaymentFlow: ObservableObject {
    @Published var tossRequest: TossPaymentRequest?
    @Published var message: String?
    @Published private(set) var isProcessing = false

    private let session: CheckoutSession

    init() {
        self.session = .shared
    }

    init(session: CheckoutSession) {
        self.session = session
    }

    func start(method: CheckoutPaymentMethod, onComplete: @escaping (CheckoutPaymentMethod) -> Void) {
        guard session.isLive else {
            onComplete(method)
            return
        }
        guard let clientKey = CheckoutSession.tossClientKey else {
            message = CheckoutSessionError.missingClientKey.errorDescription
            return
        }
        isProcessing = true
        Task {
            defer { isProcessing = false }
            do {
                let order = try await session.createOrderIfNeeded()
                guard let orderNo = order.orderNo else {
                    message = "주문번호를 받지 못했습니다. 잠시 후 다시 시도해 주세요."
                    return
                }
                tossRequest = TossPaymentRequest(
                    clientKey: clientKey,
                    method: method,
                    orderNo: orderNo,
                    orderName: order.orderName ?? session.orderSummaryTitle,
                    amount: order.amount,
                    customerName: session.address?.recipient
                )
            } catch {
                message = session.message(for: error)
            }
        }
    }

    func handle(
        _ result: TossPaymentResult,
        method: CheckoutPaymentMethod,
        onComplete: @escaping (CheckoutPaymentMethod) -> Void
    ) {
        tossRequest = nil
        switch result {
        case let .success(paymentKey, orderNo, amount):
            isProcessing = true
            Task {
                defer { isProcessing = false }
                do {
                    try await session.confirmPayment(paymentKey: paymentKey, orderNo: orderNo, amount: amount, method: method)
                    onComplete(method)
                } catch {
                    message = session.message(for: error)
                }
            }
        case let .failure(code, failureMessage):
            let cancelled = ["USER_CANCEL", "PAY_PROCESS_CANCELED"].contains(code)
            message = cancelled ? "결제를 취소했습니다." : failureMessage
        }
    }
}

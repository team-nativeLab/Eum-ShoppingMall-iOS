import Foundation

/// One SKU line the member is about to order (from the cart or "바로 구매").
struct CheckoutLine: Identifiable, Equatable {
    let skuID: Int64
    let title: String
    let option: String
    let quantity: Int
    let unitPrice: Int

    var id: Int64 { skuID }
    var lineTotal: Int { unitPrice * quantity }
}

/// Delivery address sent with `POST /api/v1/orders`.
struct CheckoutDeliveryAddress: Equatable {
    let recipient: String
    let phone: String
    let zipCode: String
    let address: String
    let detail: String
    let isDefault: Bool

    var fullAddress: String {
        detail.isEmpty ? address : "\(address)\n\(detail)"
    }
}

/// Virtual-account deposit details returned after a `VIRTUAL_ACCOUNT` payment is confirmed.
struct CheckoutVirtualAccount: Equatable {
    let bankName: String
    let accountNumber: String
    let accountHolder: String
    let dueDate: String
}

enum CheckoutSessionError: LocalizedError {
    case emptyOrder
    case missingAddress
    case missingClientKey

    var errorDescription: String? {
        switch self {
        case .emptyOrder: "주문할 상품이 없습니다."
        case .missingAddress: "배송지를 먼저 등록해 주세요."
        case .missingClientKey: "결제 설정(토스 클라이언트 키)이 없어 결제를 진행할 수 없습니다."
        }
    }
}

/// Shared state for the 배송지 → 결제 → 완료 checkout flow.
///
/// Live runs create the order on the server, open the Toss payment window and confirm the payment.
/// UI-test and debug-screen runs (`CatalogRepository.usesLocalSamples`) keep the Figma sample screens.
@MainActor
final class CheckoutSession: ObservableObject {
    static let shared = CheckoutSession()

    @Published private(set) var lines: [CheckoutLine] = []
    @Published private(set) var address: CheckoutDeliveryAddress?
    @Published var deliveryRequest: String?
    @Published private(set) var baseShippingFee = 0
    @Published private(set) var freeShippingThreshold: Int?
    @Published private(set) var shippingMethodLabel = "일반 배송 (2~3일)"
    @Published private(set) var paymentMethodIDs: [String] = []
    @Published private(set) var isLoadingContext = false
    @Published private(set) var contextError: String?
    @Published private(set) var completedOrder: CheckoutCompletedOrder?
    @Published private(set) var virtualAccount: CheckoutVirtualAccount?

    private var idempotencyKey = UUID().uuidString
    private var pendingOrder: APIOrderCreateResponse?

    var isLive: Bool { !CatalogRepository.usesLocalSamples }

    var itemTotal: Int { lines.reduce(0) { $0 + $1.lineTotal } }

    var shippingFee: Int {
        guard itemTotal > 0 else { return 0 }
        if let freeShippingThreshold, itemTotal >= freeShippingThreshold { return 0 }
        return baseShippingFee
    }

    var paymentTotal: Int { itemTotal + shippingFee }

    /// The order the live run just placed, for 주문 상세 (`GET /orders/{orderNo}` reloads the rest).
    func completedOrderHistoryItem(paymentMethod: CheckoutPaymentMethod) -> OrderHistoryItem? {
        guard isLive, let completed = completedOrder, !completed.orderNumber.isEmpty else { return nil }
        return OrderHistoryItem(
            id: completed.orderNumber,
            status: paymentMethod == .virtualAccount ? .awaitingPayment : .paymentComplete,
            orderDate: "",
            orderNumber: completed.orderNumber,
            productName: orderSummaryTitle,
            priceAndQuantity: completed.paymentAmount
        )
    }

    var orderSummaryTitle: String {
        guard let first = lines.first else { return "주문 상품" }
        return lines.count > 1 ? "\(first.title) 외 \(lines.count - 1)건" : first.title
    }

    static var tossClientKey: String? {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "TOSS_CLIENT_KEY") as? String else { return nil }
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed.hasPrefix("$(") ? nil : trimmed
    }

    /// Starts a new checkout. Every new start gets a fresh Idempotency-Key.
    func start(lines: [CheckoutLine]) {
        self.lines = lines
        deliveryRequest = nil
        pendingOrder = nil
        completedOrder = nil
        virtualAccount = nil
        idempotencyKey = UUID().uuidString
    }

    /// Loads the default address (`GET /me/addresses`) and the checkout policy (`GET /checkout/options`).
    func loadContext() async {
        guard isLive else { return }
        isLoadingContext = true
        defer { isLoadingContext = false }
        contextError = nil

        if let options = try? await AppServices.shared.api?.discovery.checkoutOptions() {
            baseShippingFee = Int(options.shippingFee ?? 0)
            freeShippingThreshold = options.freeShippingThreshold.map(Int.init)
            paymentMethodIDs = (options.paymentMethods ?? []).compactMap(\.id)
            if let method = options.shippingMethods?.first {
                let detail = method.description.map { " (\($0))" } ?? ""
                shippingMethodLabel = "\(method.label ?? "일반 배송")\(detail)"
            }
        }

        do {
            let addresses = try await AppServices.shared.myAddresses()
            let chosen = addresses.first(where: { $0.isDefault == true }) ?? addresses.first
            address = chosen.flatMap(Self.deliveryAddress)
        } catch {
            contextError = Self.message(for: error, fallback: "배송지를 불러오지 못했습니다.")
        }
    }

    /// Creates the order once per checkout. A cancelled payment window reuses the same pending order.
    func createOrderIfNeeded() async throws -> APIOrderCreateResponse {
        if let pendingOrder { return pendingOrder }
        guard !lines.isEmpty else { throw CheckoutSessionError.emptyOrder }
        guard let address else { throw CheckoutSessionError.missingAddress }
        let request = deliveryRequest?.trimmingCharacters(in: .whitespacesAndNewlines)
        let response = try await AppServices.shared.createMyOrder(
            items: lines.map { APIOrderItemRequest(skuId: $0.skuID, quantity: $0.quantity) },
            delivery: APIOrderDeliveryRequest(
                recipient: address.recipient,
                recipientPhone: address.phone,
                zipCode: address.zipCode,
                address: address.address,
                addressDetail: address.detail.isEmpty ? nil : address.detail,
                deliveryRequest: (request?.isEmpty ?? true) ? nil : request
            ),
            idempotencyKey: idempotencyKey
        )
        pendingOrder = response
        return response
    }

    /// Confirms the Toss payment. A pending confirmation (202) is resolved by re-reading the order.
    func confirmPayment(paymentKey: String, orderNo: String, amount: Int64, method: CheckoutPaymentMethod) async throws {
        let detail: APIOrderDetail
        do {
            detail = try await AppServices.shared.confirmMyPayment(paymentKey: paymentKey, orderNo: orderNo, amount: amount)
        } catch {
            guard let reloaded = try? await AppServices.shared.myOrder(orderNo: orderNo),
                  Self.isPaymentAccepted(reloaded.status) else { throw error }
            detail = reloaded
        }
        complete(with: detail, method: method)
    }

    func message(for error: Error) -> String {
        Self.message(for: error, fallback: "결제를 진행하지 못했습니다. 잠시 후 다시 시도해 주세요.")
    }

    private func complete(with detail: APIOrderDetail, method: CheckoutPaymentMethod) {
        let shipping = detail.shippingAddress
        let addressText = [shipping?.address, shipping?.addressDetail]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        completedOrder = CheckoutCompletedOrder(
            orderNumber: detail.orderNo ?? pendingOrder?.orderNo ?? "",
            paymentAmount: "₩\(detail.totalAmount.formatted())",
            paymentMethod: method,
            shippingAddress: addressText.isEmpty ? (address?.address ?? "") : addressText
        )
        if let account = detail.payment?.virtualAccount {
            virtualAccount = CheckoutVirtualAccount(
                bankName: Self.bankName(code: account.bankCode),
                accountNumber: account.accountNumber ?? "",
                accountHolder: account.customerName ?? "",
                dueDate: Self.displayDate(account.dueDate)
            )
        }
        pendingOrder = nil
        idempotencyKey = UUID().uuidString
    }

    private static func deliveryAddress(_ response: APIMemberAddressResponse) -> CheckoutDeliveryAddress? {
        guard let recipient = response.recipient, let phone = response.recipientPhone,
              let zipCode = response.zipCode, let address = response.address else { return nil }
        return CheckoutDeliveryAddress(
            recipient: recipient,
            phone: phone,
            zipCode: zipCode,
            address: address,
            detail: response.addressDetail ?? "",
            isDefault: response.isDefault ?? false
        )
    }

    /// Paid orders and virtual-account orders waiting for the deposit both count as accepted.
    private static func isPaymentAccepted(_ status: String?) -> Bool {
        if status?.uppercased().contains("DEPOSIT") == true { return true }
        let mapped = OrderHistoryViewModel.status(from: status)
        return mapped != .cancelled && mapped != .awaitingPayment
    }

    /// `2026-12-02T23:59:59+09:00` → `2026.12.02 23:59까지`.
    private static func displayDate(_ raw: String?) -> String {
        guard let raw, raw.count >= 16 else { return raw ?? "" }
        let date = raw.prefix(10).replacingOccurrences(of: "-", with: ".")
        let time = raw.dropFirst(11).prefix(5)
        return "\(date) \(time)까지"
    }

    /// Toss bank codes for virtual-account banks; unknown codes are shown as-is.
    private static func bankName(code: String?) -> String {
        let names = [
            "39": "경남은행", "34": "광주은행", "12": "단위농협", "32": "부산은행", "45": "새마을금고",
            "64": "산림조합", "88": "신한은행", "48": "신협", "27": "씨티은행", "20": "우리은행",
            "71": "우체국", "50": "저축은행", "37": "전북은행", "35": "제주은행", "90": "카카오뱅크",
            "89": "케이뱅크", "92": "토스뱅크", "81": "하나은행", "54": "HSBC", "03": "기업은행",
            "06": "국민은행", "31": "대구은행", "02": "산업은행", "11": "농협은행", "23": "SC제일은행",
            "07": "수협은행"
        ]
        guard let code else { return "" }
        return names[code] ?? code
    }

    private static func message(for error: Error, fallback: String) -> String {
        if let error = error as? CheckoutSessionError { return error.errorDescription ?? fallback }
        if case APIClientError.serverRejected(_, let message, _) = error, !message.isEmpty { return message }
        if case APIClientError.httpFailure(_, let payload) = error, let message = payload?.message, !message.isEmpty {
            return message
        }
        return fallback
    }
}

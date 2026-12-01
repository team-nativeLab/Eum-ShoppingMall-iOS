import Combine
import Foundation

struct OrderDetailProduct: Identifiable, Equatable {
    let id: String
    let name: String
    let status: OrderHistoryStatus
    let option: String
    let priceAndQuantity: String
}

struct OrderDetailRow: Identifiable, Equatable {
    let title: String
    let value: String

    var id: String { title }
}

@MainActor
final class OrderDetailViewModel: ObservableObject {
    let order: OrderHistoryItem
    @Published private(set) var products: [OrderDetailProduct]
    @Published private(set) var shippingRows = [
        OrderDetailRow(title: "받는 분", value: "홍길동"),
        OrderDetailRow(title: "연락처", value: "010-0000-0000"),
        OrderDetailRow(title: "주소", value: "(00000) 주소 상세주소"),
        OrderDetailRow(title: "요청사항", value: "배송 요청사항")
    ]
    @Published private(set) var paymentRows = [
        OrderDetailRow(title: "상품 금액", value: "₩00,000"),
        OrderDetailRow(title: "배송비", value: "₩0"),
        OrderDetailRow(title: "쿠폰 할인", value: "-₩0"),
        OrderDetailRow(title: "적립금 사용", value: "-0원")
    ]
    @Published private(set) var totalPaid = "₩00,000"
    @Published private(set) var paymentMethod = "카드명"
    @Published private(set) var expectedPoints = "0원"
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    init(order: OrderHistoryItem) {
        self.order = order
        products = [
            OrderDetailProduct(
                id: "\(order.id)-product-1",
                name: order.productName,
                status: order.status,
                option: "옵션명",
                priceAndQuantity: "₩00,000 · 1개"
            ),
            OrderDetailProduct(
                id: "\(order.id)-product-2",
                name: order.productName,
                status: order.status,
                option: "옵션명",
                priceAndQuantity: "₩00,000 · 1개"
            )
        ]
    }

    func loadDetails() async {
        guard !CatalogRepository.usesLocalSamples else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let detail = try await AppServices.shared.myOrder(orderNo: order.orderNumber)
            apply(detail)
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func apply(_ detail: APIOrderDetail) {
        products = (detail.items ?? []).enumerated().map { index, item in
            OrderDetailProduct(
                id: String(item.id ?? item.skuId ?? Int64(index)),
                name: item.productName ?? "주문 상품",
                status: OrderHistoryViewModel.status(from: item.status ?? detail.status),
                option: item.optionName ?? "옵션 정보 없음",
                priceAndQuantity: "₩\(item.orderPrice.formatted()) · \(item.quantity)개"
            )
        }

        let address = detail.shippingAddress
        let fullAddress = [address?.address, address?.addressDetail]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let postalAddress = [address?.zipCode.map { "(\($0))" }, fullAddress]
            .compactMap { $0 }
            .joined(separator: " ")
        shippingRows = [
            OrderDetailRow(title: "받는 분", value: address?.recipient ?? "정보 없음"),
            OrderDetailRow(title: "연락처", value: address?.recipientPhone ?? "정보 없음"),
            OrderDetailRow(title: "주소", value: postalAddress.isEmpty ? "정보 없음" : postalAddress),
            OrderDetailRow(title: "요청사항", value: address?.deliveryRequest ?? "없음")
        ]

        paymentRows = [
            OrderDetailRow(title: "상품 금액", value: won(detail.itemAmount)),
            OrderDetailRow(title: "배송비", value: won(detail.shippingFee)),
            OrderDetailRow(title: "할인", value: "-\(won(detail.discountAmount))"),
            OrderDetailRow(title: "승인 금액", value: won(detail.payment?.approvedAmount ?? detail.totalAmount))
        ]
        totalPaid = won(detail.totalAmount)
        paymentMethod = detail.payment?.method ?? "정보 없음"
        expectedPoints = "서버 제공 정보 없음"
    }

    private func won(_ amount: Int64) -> String { "₩\(amount.formatted())" }
}

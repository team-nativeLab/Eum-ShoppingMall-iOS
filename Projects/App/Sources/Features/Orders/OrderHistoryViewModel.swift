import Combine
import Foundation
import SwiftUI

enum OrderHistoryStatus: String, CaseIterable, Identifiable {
    case all = "전체"
    case awaitingPayment = "입금대기"
    case paymentComplete = "결제완료"
    case preparing = "배송준비"
    case inTransit = "배송중"
    case delivered = "배송완료"
    case cancelled = "취소완료"
    case other = "기타"

    var id: String { rawValue }
}

/// Figma HF/Badge colors for order states (A-16, A-17, A-19s).
extension OrderHistoryStatus {
    var badgeForeground: Color {
        switch self {
        case .awaitingPayment, .paymentComplete: EUMColor.warningSwiftUI
        case .delivered: EUMColor.successSwiftUI
        default: EUMColor.text2SwiftUI
        }
    }

    var badgeBackground: Color {
        switch self {
        case .awaitingPayment, .paymentComplete: EUMColor.warningTintSwiftUI
        case .delivered: EUMColor.successTintSwiftUI
        default: .clear
        }
    }

    var badgeBorder: Color {
        switch self {
        case .preparing, .inTransit: EUMColor.lineStrongSwiftUI
        default: .clear
        }
    }
}

enum OrderHistoryPeriod: String, CaseIterable, Identifiable {
    case threeMonths = "최근 3개월"
    case sixMonths = "최근 6개월"
    case oneYear = "최근 1년"
    case all = "전체 기간"

    var id: String { rawValue }
}

struct OrderHistoryItem: Identifiable, Equatable {
    let id: String
    let status: OrderHistoryStatus
    let orderDate: String
    let orderNumber: String
    let productName: String
    let priceAndQuantity: String
    var depositDeadline: String?
    var extraProductCount: Int?

    static let samples = [
        OrderHistoryItem(
            id: "order-waiting-1",
            status: .awaitingPayment,
            orderDate: "0000.00.00",
            orderNumber: "0000000000",
            productName: "제품명",
            priceAndQuantity: "₩00,000 · 1개",
            depositDeadline: "입금 기한 0000.00.00까지"
        ),
        OrderHistoryItem(
            id: "order-paid-1",
            status: .paymentComplete,
            orderDate: "0000.00.00",
            orderNumber: "0000000000",
            productName: "제품명",
            priceAndQuantity: "₩00,000 · 1개",
            extraProductCount: 0
        ),
        OrderHistoryItem(
            id: "order-transit-1",
            status: .inTransit,
            orderDate: "0000.00.00",
            orderNumber: "0000000000",
            productName: "제품명",
            priceAndQuantity: "₩00,000 · 1개"
        ),
        OrderHistoryItem(
            id: "order-delivered-1",
            status: .delivered,
            orderDate: "0000.00.00",
            orderNumber: "0000000000",
            productName: "제품명",
            priceAndQuantity: "₩00,000 · 1개"
        )
    ]
}

@MainActor
final class OrderHistoryViewModel: ObservableObject {
    @Published var selectedStatus = OrderHistoryStatus.all
    @Published var selectedPeriod = OrderHistoryPeriod.threeMonths
    @Published private(set) var orders: [OrderHistoryItem]
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    let usesLocalSamples: Bool

    init(
        orders: [OrderHistoryItem] = OrderHistoryItem.samples,
        initialStatus: OrderHistoryStatus = .all,
        usesLocalSamples: Bool = true
    ) {
        self.orders = orders
        selectedStatus = initialStatus
        self.usesLocalSamples = usesLocalSamples
    }

    var filteredOrders: [OrderHistoryItem] {
        guard selectedStatus != .all else { return orders }
        return orders.filter { $0.status == selectedStatus }
    }

    func selectStatus(_ status: OrderHistoryStatus) {
        selectedStatus = status
    }

    func selectPeriod(_ period: OrderHistoryPeriod) {
        selectedPeriod = period
    }

    func loadOrders() async {
        guard !usesLocalSamples else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await AppServices.shared.myOrders()
            orders = page.content.compactMap(Self.historyItem(from:))
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func cancelOrder(_ order: OrderHistoryItem) async -> Bool {
        guard !usesLocalSamples else { return false }
        do {
            let response = try await AppServices.shared.cancelMyOrder(orderNo: order.orderNumber)
            if let updated = Self.historyItem(from: response, fallback: order),
               let index = orders.firstIndex(where: { $0.id == order.id }) {
                orders[index] = updated
            }
            errorMessage = nil
            return true
        } catch is CancellationError {
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    static func historyItem(from summary: APIOrderSummary) -> OrderHistoryItem? {
        guard let orderNo = summary.orderNo, !orderNo.isEmpty else { return nil }
        return OrderHistoryItem(
            id: orderNo,
            status: status(from: summary.status),
            orderDate: displayDate(summary.createdAt),
            orderNumber: orderNo,
            productName: summary.orderName ?? "주문 상품",
            priceAndQuantity: "₩\(summary.totalAmount.formatted()) · 주문"
        )
    }

    static func historyItem(from detail: APIOrderDetail, fallback: OrderHistoryItem) -> OrderHistoryItem? {
        guard let orderNo = detail.orderNo, !orderNo.isEmpty else { return fallback }
        return OrderHistoryItem(
            id: orderNo,
            status: status(from: detail.status),
            orderDate: displayDate(detail.createdAt) == "날짜 미상" ? fallback.orderDate : displayDate(detail.createdAt),
            orderNumber: orderNo,
            productName: detail.orderName ?? fallback.productName,
            priceAndQuantity: "₩\(detail.totalAmount.formatted()) · 주문"
        )
    }

    static func status(from rawValue: String?) -> OrderHistoryStatus {
        switch rawValue?.uppercased() {
        case "PAYMENT_PENDING", "PENDING_PAYMENT", "WAITING_FOR_PAYMENT", "UNPAID": .awaitingPayment
        case "PAID", "PAYMENT_COMPLETED", "CONFIRMED": .paymentComplete
        case "PREPARING", "SHIPPING_PREPARATION", "READY_TO_SHIP": .preparing
        case "SHIPPING", "IN_TRANSIT", "DELIVERING": .inTransit
        case "DELIVERED", "COMPLETED": .delivered
        case "CANCELLED", "CANCELED": .cancelled
        default: .other
        }
    }

    private static func displayDate(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "날짜 미상" }
        let date = String(value.prefix(10))
        return date.replacingOccurrences(of: "-", with: ".")
    }
}

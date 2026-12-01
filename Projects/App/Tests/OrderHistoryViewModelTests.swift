import XCTest
@testable import EumShoppingMall

final class OrderHistoryViewModelTests: XCTestCase {
    @MainActor
    func testOrderHistoryFiltersOrdersBySelectedStatus() {
        let viewModel = OrderHistoryViewModel()
        XCTAssertEqual(viewModel.filteredOrders.count, 4)

        viewModel.selectStatus(.inTransit)
        XCTAssertEqual(viewModel.filteredOrders.map(\.id), ["order-transit-1"])

        viewModel.selectStatus(.preparing)
        XCTAssertTrue(viewModel.filteredOrders.isEmpty)

        viewModel.selectStatus(.all)
        XCTAssertEqual(viewModel.filteredOrders.count, 4)
    }

    @MainActor
    func testOrderHistoryPeriodSelectionUpdatesVisibleValue() {
        let viewModel = OrderHistoryViewModel()
        viewModel.selectPeriod(.oneYear)
        XCTAssertEqual(viewModel.selectedPeriod, .oneYear)
    }

    @MainActor
    func testOrderStatusEntryStartsWithTheSelectedStatus() {
        let viewModel = OrderHistoryViewModel(initialStatus: .inTransit)
        XCTAssertEqual(viewModel.selectedStatus, .inTransit)
        XCTAssertEqual(viewModel.filteredOrders.map(\.id), ["order-transit-1"])
    }

    @MainActor
    func testEmptyOrderHistoryHasNoFilteredOrders() {
        let viewModel = OrderHistoryViewModel(orders: [])
        XCTAssertTrue(viewModel.filteredOrders.isEmpty)
    }

    @MainActor
    func testServerOrderSummaryMapsFieldsAndStatus() {
        let summary = APIOrderSummary(
            id: 7,
            orderNo: "ORD-007",
            status: "IN_TRANSIT",
            orderName: "안전모 외 1건",
            totalAmount: 42_000,
            createdAt: "2026-12-01T10:00:00"
        )

        let order = OrderHistoryViewModel.historyItem(from: summary)

        XCTAssertEqual(order?.id, "ORD-007")
        XCTAssertEqual(order?.status, .inTransit)
        XCTAssertEqual(order?.orderDate, "2026.12.01")
        XCTAssertEqual(order?.productName, "안전모 외 1건")
        XCTAssertEqual(order?.priceAndQuantity, "₩42,000 · 주문")
    }

}

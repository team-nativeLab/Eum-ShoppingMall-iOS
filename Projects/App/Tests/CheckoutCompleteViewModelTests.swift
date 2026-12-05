import XCTest
@testable import EumShoppingMall

@MainActor
final class CheckoutCompleteViewModelTests: XCTestCase {
    func testCompletionShowsMockOrderSummaryFromDesign() {
        let viewModel = CheckoutCompleteViewModel()

        XCTAssertEqual(viewModel.order.orderNumber, "0000000000")
        XCTAssertEqual(viewModel.order.paymentAmount, "₩00,000")
        XCTAssertEqual(viewModel.order.paymentMethod, .creditCard)
        XCTAssertEqual(viewModel.order.shippingAddress, "서울특별시 00구 00로 00")
    }

    func testVirtualAccountCompletionHasDepositInformation() {
        let viewModel = CheckoutCompleteViewModel(paymentMethod: .virtualAccount)

        XCTAssertEqual(viewModel.order.paymentMethod, .virtualAccount)
        XCTAssertEqual(viewModel.bankName, "00은행")
        XCTAssertEqual(viewModel.accountNumber, "000-000000-00000")
        XCTAssertEqual(viewModel.accountHolder, "예금주명")
        XCTAssertEqual(viewModel.depositDeadline, "0000.00.00 00:00까지")
    }

    func testLiveRunWithoutServerOrderShowsMissingInsteadOfSamples() {
        let viewModel = CheckoutCompleteViewModel(paymentMethod: .virtualAccount, isLive: true)

        XCTAssertEqual(viewModel.orderNumberText, "주문번호를 확인할 수 없어요")
        XCTAssertFalse(viewModel.canShowOrderDetails)
        XCTAssertEqual(viewModel.order.paymentAmount, "주문 시 확인")
        XCTAssertEqual(viewModel.order.shippingAddress, "정보 없음")
        XCTAssertEqual(viewModel.bankName, "정보 없음")
        XCTAssertEqual(viewModel.accountNumber, "정보 없음")
        XCTAssertEqual(viewModel.depositDeadline, "정보 없음")
        XCTAssertFalse(viewModel.hasAccountNumber)
    }

    func testLiveRunFillsOnlyMissingFields() {
        let completed = CheckoutCompletedOrder(
            orderNumber: "20261205-0001", paymentAmount: "₩12,000", paymentMethod: .creditCard, shippingAddress: ""
        )
        let viewModel = CheckoutCompleteViewModel(completed: completed, isLive: true)

        XCTAssertEqual(viewModel.orderNumberText, "주문번호 20261205-0001")
        XCTAssertTrue(viewModel.canShowOrderDetails)
        XCTAssertEqual(viewModel.order.paymentAmount, "₩12,000")
        XCTAssertEqual(viewModel.order.shippingAddress, "정보 없음")
    }
}

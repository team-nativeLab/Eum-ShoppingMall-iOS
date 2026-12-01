import XCTest
@testable import EumShoppingMall

@MainActor
final class ProductOptionsSheetViewModelTests: XCTestCase {
    func testSelectionTracksSKUQuantityAndTotalPrice() {
        let viewModel = ProductOptionsSheetViewModel(options: [
            ProductOptionChoice(skuID: 42, name: "L", price: 12_500, isSoldOut: false),
            ProductOptionChoice(skuID: 43, name: "XL", price: 15_000, isSoldOut: false)
        ])

        viewModel.add(optionID: "42")
        viewModel.increment(optionID: "42")
        viewModel.add(optionID: "43")

        XCTAssertEqual(viewModel.totalCount, 3)
        XCTAssertEqual(viewModel.totalPrice, 40_000)
        XCTAssertEqual(viewModel.selections, [
            ProductOptionSelection(skuID: 42, quantity: 2),
            ProductOptionSelection(skuID: 43, quantity: 1)
        ])
    }

    func testSoldOutOptionCannotBeSelected() {
        let viewModel = ProductOptionsSheetViewModel(options: [
            ProductOptionChoice(skuID: 99, name: "품절 옵션", price: 7_000, isSoldOut: true)
        ])

        viewModel.add(optionID: "99")

        XCTAssertTrue(viewModel.selections.isEmpty)
        XCTAssertEqual(viewModel.totalCount, 0)
    }
}

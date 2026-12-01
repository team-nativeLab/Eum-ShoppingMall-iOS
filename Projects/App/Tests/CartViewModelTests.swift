import XCTest
@testable import EumShoppingMall

@MainActor
final class CartViewModelTests: XCTestCase {
    func testMockCartHasTwoSelectedItemsAndOneSoldOutItem() {
        let viewModel = CartViewModel(usesLocalSamples: true)

        XCTAssertEqual(viewModel.items.count, 3)
        XCTAssertEqual(viewModel.selectedCount, 2)
        XCTAssertTrue(viewModel.items.last?.isSoldOut == true)
    }

    func testSelectAllDoesNotSelectSoldOutItem() async {
        let viewModel = CartViewModel(usesLocalSamples: true)

        _ = await viewModel.toggleSelection(itemID: "cart-1")
        _ = await viewModel.toggleSelectAll()

        XCTAssertEqual(viewModel.selectedCount, 2)
        XCTAssertFalse(viewModel.items.last?.isSelected ?? true)
    }

    func testQuantityCannotFallBelowOneAndSoldOutQuantityDoesNotChange() async {
        let viewModel = CartViewModel(usesLocalSamples: true)

        _ = await viewModel.changeQuantity(itemID: "cart-1", by: -1)
        _ = await viewModel.changeQuantity(itemID: "cart-3", by: 1)

        XCTAssertEqual(viewModel.items.first?.quantity, 1)
        XCTAssertEqual(viewModel.items.last?.quantity, 1)
    }

    func testRemoveSelectedLeavesSoldOutItem() async {
        let viewModel = CartViewModel(usesLocalSamples: true)

        _ = await viewModel.removeSelected()

        XCTAssertEqual(viewModel.items.map(\.id), ["cart-3"])
        XCTAssertEqual(viewModel.selectedCount, 0)
    }

    func testMixedPricingCartExcludesQuoteItemFromSelection() async {
        let viewModel = CartViewModel(items: CartItem.mixedPricingItems)

        XCTAssertEqual(viewModel.selectionItemCount, 2)
        XCTAssertEqual(viewModel.selectedCount, 2)
        XCTAssertTrue(viewModel.items.last?.isQuoteProduct == true)

        _ = await viewModel.toggleSelectAll()

        XCTAssertEqual(viewModel.selectedCount, 0)
        XCTAssertFalse(viewModel.items.last?.isSelected ?? true)
    }

    func testQuoteItemCannotBeSelectedButCanChangeInquiryQuantity() async {
        let viewModel = CartViewModel(items: CartItem.mixedPricingItems)

        _ = await viewModel.toggleSelection(itemID: "cart-quote-1")
        _ = await viewModel.changeQuantity(itemID: "cart-quote-1", by: 1)

        XCTAssertFalse(viewModel.items.last?.isSelected ?? true)
        XCTAssertEqual(viewModel.items.last?.quantity, 2)
    }

    func testZeroOrderCartHasOnlyUnselectableQuoteItems() async {
        let viewModel = CartViewModel(items: CartItem.zeroOrderItems)

        XCTAssertEqual(viewModel.selectionItemCount, 0)
        XCTAssertEqual(viewModel.selectedCount, 0)
        XCTAssertEqual(viewModel.quoteItemCount, 2)

        _ = await viewModel.toggleSelectAll()
        _ = await viewModel.removeSelected()

        XCTAssertEqual(viewModel.items.count, 2)
        XCTAssertEqual(viewModel.quoteItemCount, 2)
    }

    func testOrderTotalSumsSelectedOrderableItems() async {
        let viewModel = CartViewModel(items: CartItem.mixedPricingItems)

        XCTAssertEqual(viewModel.orderTotal, 72_000)
        XCTAssertEqual(viewModel.excludedItemCount, 1)

        _ = await viewModel.changeQuantity(itemID: "cart-priced-2", by: 1)
        XCTAssertEqual(viewModel.orderTotal, 126_000)

        _ = await viewModel.toggleSelection(itemID: "cart-priced-1")
        XCTAssertEqual(viewModel.orderTotal, 108_000)
    }

    func testZeroOrderCartHasNoTotal() {
        let viewModel = CartViewModel(items: CartItem.zeroOrderItems)

        XCTAssertEqual(viewModel.orderTotal, 0)
        XCTAssertEqual(CartItem.wonText(viewModel.orderTotal), "₩0")
    }

    func testShippingFeeAppliesBelowFreeShippingThreshold() async {
        let viewModel = CartViewModel(items: CartItem.mixedPricingItems)
        viewModel.applyShippingPolicy(CartShippingPolicy(fee: 5_000, freeShippingThreshold: 100_000))

        XCTAssertEqual(viewModel.shippingFee, 5_000)
        XCTAssertEqual(viewModel.paymentTotal, 77_000)

        _ = await viewModel.changeQuantity(itemID: "cart-priced-1", by: 2)
        XCTAssertEqual(viewModel.orderTotal, 108_000)
        XCTAssertEqual(viewModel.shippingFee, 0)
        XCTAssertEqual(viewModel.paymentTotal, 108_000)
    }

    func testEmptyOrderHasNoShippingFee() {
        let viewModel = CartViewModel(items: CartItem.zeroOrderItems)
        viewModel.applyShippingPolicy(CartShippingPolicy(fee: 5_000, freeShippingThreshold: 100_000))

        XCTAssertEqual(viewModel.shippingFee, 0)
        XCTAssertEqual(viewModel.paymentTotal, 0)
    }
}

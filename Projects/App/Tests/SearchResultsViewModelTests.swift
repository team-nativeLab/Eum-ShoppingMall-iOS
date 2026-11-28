import XCTest
@testable import EumShoppingMall

final class SearchResultsViewModelTests: XCTestCase {
    @MainActor
    func testLimitsMockResultsToFourAndMarksQuoteProduct() {
        let viewModel = SearchResultsViewModel(products: makeProducts(count: 6))

        XCTAssertEqual(viewModel.visibleProducts.count, 4)
        XCTAssertEqual(viewModel.visibleProducts.filter(\.isPriceHidden).count, 1)
        XCTAssertTrue(viewModel.visibleProducts.last?.isPriceHidden == true)
    }

    @MainActor
    func testPriceFilterShowsOnlyQuoteProducts() {
        let viewModel = SearchResultsViewModel(products: makeProducts(count: 4))
        viewModel.priceFilter = .quote

        XCTAssertEqual(viewModel.visibleProducts.map(\.id), ["product-3"])
    }

    @MainActor
    func testFavoriteCanBeToggled() {
        let viewModel = SearchResultsViewModel(products: makeProducts(count: 4))

        viewModel.toggleFavorite(productID: "product-0")

        XCTAssertTrue(viewModel.visibleProducts[0].isFavorite)
    }

    @MainActor
    func testMockEmptyQuerySwitchesBetweenEmptyAndResultsStates() {
        let viewModel = SearchResultsViewModel(
            products: makeProducts(count: 4),
            searchQuery: SearchResultsViewModel.mockEmptyResultQuery
        )

        XCTAssertTrue(viewModel.hasNoResults)

        viewModel.updateSearchQuery("안전모")

        XCTAssertFalse(viewModel.hasNoResults)
    }

    private func makeProducts(count: Int) -> [HomeProduct] {
        (0..<count).map { index in
            HomeProduct(
                id: "product-\(index)",
                title: "제품명",
                price: "₩00,000",
                imageName: nil,
                isFavorite: false,
                isSoldOut: false,
                isPriceHidden: false
            )
        }
    }

    @MainActor
    func testServerSearchReplacesResultsAndFlagsEmpty() async {
        var queries: [String] = []
        let viewModel = SearchResultsViewModel(products: [], searchQuery: "안전모") { query in
            queries.append(query)
            let match = HomeProduct(
                id: "p1", title: "세이프가드 ABS 안전모", price: "₩18,000", imageName: nil,
                isFavorite: false, isSoldOut: false, isPriceHidden: false
            )
            return query == "안전모" ? [match] : []
        }

        await viewModel.search(" 안전모 ")
        XCTAssertEqual(viewModel.products.map(\.id), ["p1"])
        XCTAssertFalse(viewModel.hasNoResults)

        await viewModel.search("없는 상품")
        XCTAssertTrue(viewModel.products.isEmpty)
        XCTAssertTrue(viewModel.hasNoResults)
        XCTAssertEqual(queries, ["안전모", "없는 상품"])
    }

    @MainActor
    func testServerSearchFailureKeepsCurrentResults() async {
        let viewModel = SearchResultsViewModel(products: [], searchQuery: "안전모") { _ in throw URLError(.timedOut) }

        await viewModel.search("안전모")

        XCTAssertFalse(viewModel.hasNoResults)
    }
}

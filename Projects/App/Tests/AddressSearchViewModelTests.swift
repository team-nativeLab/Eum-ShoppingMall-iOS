import XCTest
@testable import EumShoppingMall

@MainActor
final class AddressSearchViewModelTests: XCTestCase {
    func testSearchFindsMockAddressByJibunAddress() {
        let viewModel = AddressSearchViewModel()
        viewModel.query = "백현동"

        viewModel.search()

        XCTAssertEqual(viewModel.results.map(\.postalCode), ["13529"])
        XCTAssertEqual(viewModel.selectedResult?.address, "경기 성남시 분당구 판교역로 235")
        XCTAssertNil(viewModel.noResultsMessage)
    }

    func testSearchWithoutMatchesShowsEmptyState() {
        let viewModel = AddressSearchViewModel()
        viewModel.query = "존재하지 않는 도로"

        viewModel.search()

        XCTAssertTrue(viewModel.results.isEmpty)
        XCTAssertNotNil(viewModel.noResultsMessage)
        XCTAssertNil(viewModel.selectedResult)
    }
}

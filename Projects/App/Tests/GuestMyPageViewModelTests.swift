import XCTest
@testable import EumShoppingMall

@MainActor
final class GuestMyPageViewModelTests: XCTestCase {
    func testGuestMyPageShowsThreeRecentMockProducts() {
        let viewModel = GuestMyPageViewModel(showsSamples: true)

        XCTAssertEqual(viewModel.recentProducts.count, 3)
        XCTAssertTrue(viewModel.recentProducts.allSatisfy { $0.title == "제품명" && $0.price == "₩00,000" })
    }

    func testRealRunHidesPlaceholderRecentProducts() {
        XCTAssertTrue(GuestMyPageViewModel(showsSamples: false).recentProducts.isEmpty)
    }

    func testGuestMenuContainsOnlyPublicDestinations() {
        let viewModel = GuestMyPageViewModel()

        XCTAssertEqual(viewModel.menuItems.map(\.title), ["고객센터", "공지사항"])
    }
}

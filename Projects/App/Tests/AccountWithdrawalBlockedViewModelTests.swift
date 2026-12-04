import XCTest
@testable import EumShoppingMall

final class AccountWithdrawalBlockedViewModelTests: XCTestCase {
    func testBlockedMessageIncludesCurrentOrderCount() {
        let viewModel = AccountWithdrawalBlockedViewModel(activeOrderCount: 3)

        XCTAssertEqual(
            viewModel.blockedMessage,
            "진행 중인 주문이 3건 있어 지금은 탈퇴할 수 없습니다. 배송·반품이 끝난 뒤 다시 시도해 주세요."
        )
    }

    func testWithdrawalNoticesDoNotShowPlaceholderPeriods() {
        let viewModel = AccountWithdrawalBlockedViewModel(activeOrderCount: 1)

        XCTAssertFalse(viewModel.notices[2].contains("0년"))
        XCTAssertEqual(viewModel.notices[3], "탈퇴한 이메일로는 일정 기간 다시 가입할 수 없습니다.")
    }
}

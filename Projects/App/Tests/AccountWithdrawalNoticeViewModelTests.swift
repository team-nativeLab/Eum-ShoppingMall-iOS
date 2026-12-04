import XCTest
@testable import EumShoppingMall

@MainActor
final class AccountWithdrawalNoticeViewModelTests: XCTestCase {
    func testAgreementStartsUnchecked() {
        let viewModel = AccountWithdrawalNoticeViewModel()

        XCTAssertFalse(viewModel.hasAgreedToWithdrawal)
    }

    func testWithdrawalNoticesDoNotShowPlaceholderPeriods() {
        let viewModel = AccountWithdrawalNoticeViewModel()

        XCTAssertFalse(viewModel.notices[2].contains("0년"))
        XCTAssertEqual(viewModel.notices[3], "탈퇴한 이메일로는 일정 기간 다시 가입할 수 없습니다.")
    }
}

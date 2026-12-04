import XCTest
@testable import EumShoppingMall

@MainActor
final class AccountWithdrawalReasonViewModelTests: XCTestCase {
    func testStartsWithFigmaOtherReasonAndSampleValues() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)

        XCTAssertTrue(viewModel.isOtherSelected)
        XCTAssertEqual(viewModel.reasonDetailCount, 6)
        XCTAssertTrue(viewModel.canSubmit)
    }

    func testReasonDetailIsLimitedToTwoHundredCharacters() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)
        viewModel.updateReasonDetail(String(repeating: "가", count: 205))

        XCTAssertEqual(viewModel.reasonDetailCount, 200)
    }

    func testClearingPasswordDisablesSubmission() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)
        viewModel.password = ""

        XCTAssertFalse(viewModel.canSubmit)
    }

    func testIncorrectPasswordSetsErrorState() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)
        viewModel.updatePassword("incorrect")

        XCTAssertFalse(viewModel.validatePassword())
        XCTAssertTrue(viewModel.isPasswordInvalid)
    }

    func testEditingPasswordClearsErrorState() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)
        viewModel.updatePassword("incorrect")
        _ = viewModel.validatePassword()

        viewModel.updatePassword("password1")

        XCTAssertFalse(viewModel.isPasswordInvalid)
    }

    func testMockPasswordPassesValidation() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: true)

        XCTAssertTrue(viewModel.validatePassword())
        XCTAssertFalse(viewModel.isPasswordInvalid)
    }

    func testLiveRunStartsEmptyAndRequiresInput() {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: false) { _, _, _ in }

        XCTAssertEqual(viewModel.selectedReasonID, "")
        XCTAssertEqual(viewModel.password, "")
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testLiveSubmitSendsPasswordReasonTitleAndDetail() async {
        var sentPassword: String?
        var sentReason: String?
        var sentDetail: String?
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: false) { password, reason, detail in
            sentPassword = password
            sentReason = reason
            sentDetail = detail
        }
        viewModel.selectedReasonID = "price"
        viewModel.updatePassword("secret!")

        let result = await viewModel.submit()

        XCTAssertEqual(result, .completed)
        XCTAssertEqual(sentPassword, "secret!")
        XCTAssertEqual(sentReason, "가격이 비싸요")
        XCTAssertNil(sentDetail)
    }

    func testLiveSubmitMarksWrongPassword() async {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: false) { _, _, _ in
            throw APIClientError.serverRejected(code: "INVALID_PASSWORD", message: "비밀번호가 일치하지 않습니다.", errors: nil)
        }
        viewModel.selectedReasonID = "price"
        viewModel.updatePassword("wrong")

        let result = await viewModel.submit()

        XCTAssertEqual(result, .invalidPassword)
        XCTAssertTrue(viewModel.isPasswordInvalid)
    }

    func testLiveSubmitExplainsActiveOrders() async {
        let viewModel = AccountWithdrawalReasonViewModel(usesSamples: false) { _, _, _ in
            let payload = APIErrorPayload(code: "ACCOUNT_HAS_ACTIVE_ORDERS", message: nil, errors: nil)
            throw APIClientError.httpFailure(statusCode: 409, payload: payload)
        }
        viewModel.selectedReasonID = "price"
        viewModel.updatePassword("secret!")

        let result = await viewModel.submit()

        XCTAssertEqual(result, .failed("진행 중인 주문이 있어 탈퇴할 수 없어요. 주문이 끝난 뒤 다시 시도해 주세요."))
    }
}

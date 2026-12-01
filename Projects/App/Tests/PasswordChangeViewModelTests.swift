import XCTest
@testable import EumShoppingMall

@MainActor
final class PasswordChangeViewModelTests: XCTestCase {
    func testValidPasswordChangeCallsServerAndReportsSuccess() async {
        var receivedCurrentPassword: String?
        var receivedNewPassword: String?
        let viewModel = PasswordChangeViewModel { current, new in
            receivedCurrentPassword = current
            receivedNewPassword = new
        }
        viewModel.currentPassword = "currentSecret"
        viewModel.newPassword = "NewPass123"
        viewModel.passwordConfirmation = "NewPass123"

        let result = await viewModel.submitMessage()

        XCTAssertEqual(result, "비밀번호가 변경됐습니다.")
        XCTAssertEqual(receivedCurrentPassword, "currentSecret")
        XCTAssertEqual(receivedNewPassword, "NewPass123")
    }

    func testPasswordValidationMatchesServerCharacterAndLengthRules() {
        let viewModel = PasswordChangeViewModel(changePassword: { _, _ in })
        viewModel.currentPassword = "current"
        viewModel.newPassword = "NoSpace 123"
        viewModel.passwordConfirmation = "NoSpace 123"
        XCTAssertFalse(viewModel.isNewPasswordValid)

        viewModel.newPassword = "ValidPass123"
        viewModel.passwordConfirmation = "ValidPass123"
        XCTAssertTrue(viewModel.canChangePassword)
    }

    func testServerErrorMessageIsShownWithoutReportingSuccess() async {
        let viewModel = PasswordChangeViewModel { _, _ in
            throw APIClientError.httpFailure(
                statusCode: 400,
                payload: APIErrorPayload(code: "INVALID_CURRENT_PASSWORD", message: "현재 비밀번호를 확인해 주세요.", errors: nil)
            )
        }
        viewModel.currentPassword = "wrong"
        viewModel.newPassword = "NewPass123"
        viewModel.passwordConfirmation = "NewPass123"

        let result = await viewModel.submitMessage()

        XCTAssertEqual(result, "현재 비밀번호를 확인해 주세요.")
    }
}

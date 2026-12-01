import XCTest
@testable import EumShoppingMall

final class SignUpViewModelTests: XCTestCase {
    @MainActor
    private func makeViewModel() -> SignUpViewModel {
        SignUpViewModel(
            sendEmailCode: { _ in },
            confirmEmailCode: { _, _ in "verified-token" },
            registerAccount: { _ in }
        )
    }

    @MainActor
    private func prepareVerifiedMember(_ viewModel: SignUpViewModel) async {
        viewModel.email = "member@example.com"
        viewModel.password = "password1"
        viewModel.passwordConfirmation = "password1"
        viewModel.name = "홍길동"
        viewModel.emailVerificationCode = "123456"
        _ = await viewModel.requestEmailVerification()
        _ = await viewModel.confirmEmailVerification()
        viewModel.agreeToTerms()
        viewModel.agreeToPrivacy()
    }

    @MainActor
    func testSignupRequiresEmailVerificationAndRequiredAgreements() async {
        let viewModel = makeViewModel()
        viewModel.email = "member@example.com"
        viewModel.password = "password1"
        viewModel.passwordConfirmation = "password1"
        viewModel.name = "홍길동"
        XCTAssertFalse(viewModel.canSubmit)

        _ = await viewModel.requestEmailVerification()
        viewModel.emailVerificationCode = "123456"
        _ = await viewModel.confirmEmailVerification()
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.agreeToTerms()
        viewModel.agreeToPrivacy()
        XCTAssertTrue(viewModel.canSubmit)
    }

    @MainActor
    func testEmailChangeInvalidatesServerVerificationToken() async {
        let viewModel = makeViewModel()
        await prepareVerifiedMember(viewModel)
        XCTAssertTrue(viewModel.isEmailVerified)

        viewModel.email = "updated@example.com"
        XCTAssertFalse(viewModel.isEmailVerified)
        XCTAssertFalse(viewModel.hasSentEmailVerification)
        XCTAssertFalse(viewModel.canSubmit)
    }

    @MainActor
    func testSignupUsesAPIClosureAndReportsSuccess() async {
        let viewModel = makeViewModel()
        await prepareVerifiedMember(viewModel)
        let result = await viewModel.submit()
        XCTAssertEqual(result, "회원가입이 완료됐습니다. 로그인해 주세요.")
        XCTAssertTrue(viewModel.isSignupComplete)
    }

    @MainActor
    func testInvalidPasswordAndEmailCodeDoNotPassValidation() async {
        let viewModel = makeViewModel()
        viewModel.email = "not-an-email"
        viewModel.password = "short"
        viewModel.passwordConfirmation = "short"
        viewModel.name = "홍길동"
        XCTAssertFalse(viewModel.passwordIsValid)
        let verificationResult = await viewModel.requestEmailVerification()
        XCTAssertTrue(verificationResult.contains("이메일 주소"))
        XCTAssertFalse(viewModel.canSubmit)
    }

    @MainActor
    func testBusinessSignupIsNotSubmittedWithoutSupportedBackendFields() async {
        let viewModel = makeViewModel()
        viewModel.selectMemberType(isBusiness: true)
        XCTAssertFalse(viewModel.isBusinessRegistrationVerified)
        XCTAssertFalse(viewModel.canSubmit)
        let result = await viewModel.submit()
        XCTAssertTrue(result.contains("기업 정보를 지원하지 않아"))
    }

    @MainActor
    func testAllAgreementToggleControlsOptionalAndRequiredAgreements() {
        let viewModel = makeViewModel()
        viewModel.toggleAllAgreements()
        XCTAssertTrue(viewModel.agreedToTerms)
        XCTAssertTrue(viewModel.agreedToPrivacy)
        XCTAssertTrue(viewModel.agreedToMarketing)
        viewModel.toggleAllAgreements()
        XCTAssertFalse(viewModel.agreedToTerms)
        XCTAssertFalse(viewModel.agreedToPrivacy)
        XCTAssertFalse(viewModel.agreedToMarketing)
    }
}

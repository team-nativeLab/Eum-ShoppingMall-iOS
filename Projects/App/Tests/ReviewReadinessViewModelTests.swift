import XCTest
@testable import EumShoppingMall

@MainActor
final class ReviewReadinessViewModelTests: XCTestCase {
    func testLegalDocumentLoadsBodyAndFormatsDate() async {
        let viewModel = LegalDocumentViewModel(type: "terms") { _ in
            APILegalDocumentResponse(type: "terms", version: "1.0", title: "이용약관", effectiveAt: "2026-12-01T00:00:00+09:00", body: "제1조 목적")
        }

        await viewModel.reload()

        XCTAssertEqual(viewModel.state, .loaded(effectiveDate: "2026.12.01", body: "제1조 목적"))
    }

    func testLegalDocumentFallsBackWhenNotPublished() async {
        let viewModel = LegalDocumentViewModel(type: "privacy") { _ in
            throw APIClientError.serverRejected(code: "LEGAL_DOCUMENT_NOT_FOUND", message: "문서를 찾을 수 없습니다.", errors: nil)
        }

        await viewModel.reload()

        XCTAssertEqual(viewModel.state, .unavailable)
    }

    func testPasswordLookupNeedsSentCodeBeforeContinuing() async {
        var requestedEmail: String?
        let viewModel = PasswordLookupViewModel(usesSamples: false) { requestedEmail = $0 }
        viewModel.updateEmail("member@example.com")
        XCTAssertFalse(viewModel.canContinue)

        await viewModel.requestCode()
        viewModel.updateVerificationCode("ab12-cd")

        XCTAssertEqual(requestedEmail, "member@example.com")
        XCTAssertEqual(viewModel.verificationCode, "ab12cd")
        XCTAssertTrue(viewModel.canContinue)
        XCTAssertEqual(viewModel.continueLookup()?.code, "ab12cd")
    }

    func testChangingEmailRequiresANewCode() async {
        let viewModel = PasswordLookupViewModel(usesSamples: false) { _ in }
        viewModel.updateEmail("member@example.com")
        await viewModel.requestCode()

        viewModel.updateEmail("other@example.com")

        XCTAssertFalse(viewModel.isCodeSent)
    }

    func testPasswordResetSendsEmailCodeAndNewPassword() async {
        var sent: [String] = []
        let viewModel = PasswordResetViewModel(email: "member@example.com", code: "ab12cd", usesSamples: false) {
            sent = [$0, $1, $2]
        }
        viewModel.password = "Secure1234"
        viewModel.passwordConfirmation = "Secure1234"

        let message = await viewModel.submit()

        XCTAssertNil(message)
        XCTAssertEqual(sent, ["member@example.com", "ab12cd", "Secure1234"])
    }

    func testPasswordResetShowsServerMessage() async {
        let viewModel = PasswordResetViewModel(email: "member@example.com", code: "ab12cd", usesSamples: false) { _, _, _ in
            throw APIClientError.serverRejected(code: "INVALID_CODE", message: "인증번호가 올바르지 않습니다.", errors: nil)
        }

        let message = await viewModel.submit()

        XCTAssertEqual(message, "인증번호가 올바르지 않습니다.")
    }

    func testReviewSortMapsToServerParameters() {
        XCTAssertEqual(ProductReviewsViewModel.serverSort("최신순"), "createdAt,desc")
        XCTAssertEqual(ProductReviewsViewModel.serverSort("평점 높은순"), "rating,desc")
        XCTAssertEqual(ProductReviewsViewModel.serverSort("평점 낮은순"), "rating,asc")
    }

    func testServerReviewMapsToCard() {
        let review = APIProductReviewResponse(
            id: 7, authorName: "김*수", rating: 4, content: "좋아요", optionLabel: "L",
            createdAt: "2026-11-30T10:00:00+09:00", adminReply: nil, adminRepliedAt: nil, isMine: false
        )

        let item = ProductReviewsViewModel.item(review)

        XCTAssertEqual(item.id, "7")
        XCTAssertEqual(item.date, "2026.11.30")
        XCTAssertEqual(item.rating, 4)
    }
}

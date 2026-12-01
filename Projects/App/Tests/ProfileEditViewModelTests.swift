import XCTest
@testable import EumShoppingMall

@MainActor
final class ProfileEditViewModelTests: XCTestCase {
    func testSaveSendsEditableServerFieldsAndReportsSuccess() async {
        let viewModel = ProfileEditViewModel(updateProfile: { name, phone in
            XCTAssertEqual(name, "김이음")
            XCTAssertEqual(phone, "01012345678")
        })
        viewModel.name = " 김이음 "
        viewModel.phoneNumber = "01012345678"

        let result = await viewModel.save()
        XCTAssertEqual(result, "회원 정보가 저장됐습니다.")
        XCTAssertFalse(viewModel.isSaving)
    }

    func testSaveRequiresName() async {
        let viewModel = ProfileEditViewModel(updateProfile: { _, _ in
            XCTFail("Must not update an invalid profile")
        })
        viewModel.name = "  "

        let result = await viewModel.save()
        XCTAssertEqual(result, "이름을 입력해 주세요.")
    }

    func testSaveSurfacesServerValidationError() async {
        let viewModel = ProfileEditViewModel(updateProfile: { _, _ in
            throw APIClientError.httpFailure(
                statusCode: 400,
                payload: APIErrorPayload(code: "INVALID_INPUT", message: "이름을 확인해 주세요.", errors: nil)
            )
        })
        viewModel.name = "홍길동"

        let result = await viewModel.save()
        XCTAssertEqual(result, "이름을 확인해 주세요.")
    }
}

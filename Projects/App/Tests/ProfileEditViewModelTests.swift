import XCTest
@testable import EumShoppingMall

@MainActor
final class ProfileEditViewModelTests: XCTestCase {
    func testSaveSendsOnlyTheEditableServerFieldAndReportsSuccess() async {
        let viewModel = ProfileEditViewModel(updateProfile: { name in
            XCTAssertEqual(name, "김이음")
        })
        viewModel.name = " 김이음 "
        viewModel.phoneNumber = "01012345678"

        let result = await viewModel.save()
        XCTAssertEqual(result, "회원 정보가 저장됐습니다.")
        XCTAssertFalse(viewModel.isSaving)
    }

    func testSaveRequiresName() async {
        let viewModel = ProfileEditViewModel(updateProfile: { _ in
            XCTFail("Must not update an invalid profile")
        })
        viewModel.name = "  "

        let result = await viewModel.save()
        XCTAssertEqual(result, "이름을 입력해 주세요.")
    }

    func testSaveSurfacesServerValidationError() async {
        let viewModel = ProfileEditViewModel(updateProfile: { _ in
            throw APIClientError.httpFailure(
                statusCode: 400,
                payload: APIErrorPayload(code: "INVALID_INPUT", message: "이름을 확인해 주세요.", errors: nil)
            )
        })
        viewModel.name = "홍길동"

        let result = await viewModel.save()
        XCTAssertEqual(result, "이름을 확인해 주세요.")
    }

    func testProfileUpdateRequestEncodesOnlyName() throws {
        let data = try JSONEncoder().encode(APIProfileUpdateRequest(name: "김이음"))
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])

        XCTAssertEqual(body, ["name": "김이음"])
    }

    func testPhoneNumberChangeAvailabilityIsInjectedForTheCurrentRun() {
        let liveRun = ProfileEditViewModel(updateProfile: { _ in }, allowsPhoneNumberChange: false)
        let sampleRun = ProfileEditViewModel(updateProfile: { _ in }, allowsPhoneNumberChange: true)

        XCTAssertFalse(liveRun.allowsPhoneNumberChange)
        XCTAssertTrue(sampleRun.allowsPhoneNumberChange)
    }
}

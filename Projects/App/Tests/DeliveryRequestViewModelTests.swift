import XCTest
@testable import EumShoppingMall

@MainActor
final class DeliveryRequestViewModelTests: XCTestCase {
    func testPlaceholderStartsWithFirstOptionSelected() {
        let viewModel = DeliveryRequestViewModel(initialSelection: "선택해 주세요")

        XCTAssertEqual(viewModel.selectedOption, "문 앞에 놓아 주세요")
        XCTAssertEqual(viewModel.selection, "문 앞에 놓아 주세요")
    }

    func testSelectingPresetWithDetailIncludesDetail() {
        let viewModel = DeliveryRequestViewModel(initialSelection: "선택해 주세요")

        viewModel.select("경비실에 맡겨 주세요")
        viewModel.customText = "오후에 맡겨 주세요"

        XCTAssertEqual(viewModel.selection, "경비실에 맡겨 주세요 (오후에 맡겨 주세요)")
    }

    func testDirectEntryUsesTypedTextLimitedToOneHundredCharacters() {
        let viewModel = DeliveryRequestViewModel(initialSelection: "선택해 주세요")
        viewModel.select("직접 입력")
        viewModel.customText = String(repeating: "가", count: 120)

        viewModel.limitCustomText()

        XCTAssertEqual(viewModel.customText.count, DeliveryRequestViewModel.customTextLimit)
        XCTAssertEqual(viewModel.selection, String(repeating: "가", count: 100))
    }

    func testDirectEntryWithoutTextKeepsPlaceholder() {
        let viewModel = DeliveryRequestViewModel(initialSelection: "선택해 주세요")
        viewModel.select("직접 입력")

        XCTAssertEqual(viewModel.selection, "선택해 주세요")
    }

    func testCustomInitialTextOpensDirectEntry() {
        let viewModel = DeliveryRequestViewModel(initialSelection: "벨 누르지 말아 주세요")

        XCTAssertEqual(viewModel.selectedOption, "직접 입력")
        XCTAssertEqual(viewModel.customText, "벨 누르지 말아 주세요")
    }
}

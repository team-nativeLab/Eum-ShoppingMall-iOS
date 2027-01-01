import XCTest

final class SearchResultsFigmaPreviewUITests: XCTestCase {
    @MainActor
    func testA06bMatchesLatestFigmaPlaceholderResults() {
        let app = XCUIApplication()
        app.launchArguments = ["-debug-screen", "A-06b"]
        app.launchWithLocalData()

        XCTAssertTrue(app.staticTexts["'안전모' 검색 결과 00개"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["전체 00"].exists)
        XCTAssertTrue(app.buttons["개인보호장비 00"].exists)
        XCTAssertTrue(app.buttons["작업복/유니폼 00"].exists)
        XCTAssertTrue(app.buttons["산업 현장용품 00"].exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "제품명")).count, 4)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "평점 없음")).count, 4)
        XCTAssertTrue(app.staticTexts["₩22,000"].exists)
        XCTAssertTrue(app.staticTexts["18%"].exists)
        XCTAssertTrue(app.staticTexts["₩18,000"].exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "₩00,000")).count, 2)
        XCTAssertTrue(app.staticTexts["견적 상품"].exists)
        XCTAssertTrue(app.staticTexts["가격 문의"].exists)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "A06b-search-results"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

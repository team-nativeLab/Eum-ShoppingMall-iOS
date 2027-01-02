import XCTest

final class CustomerCenterFAQSearchUITests: XCTestCase {
    @MainActor
    func testLatestFigmaFAQSearchResults() {
        let app = XCUIApplication()
        app.launchArguments = ["-debug-screen", "A-42r"]
        app.launchWithLocalData()

        XCTAssertTrue(app.staticTexts["고객센터"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["자주 묻는 질문"].exists)
        XCTAssertEqual(app.textFields["검색어"].value as? String, "배송")
        XCTAssertTrue(app.staticTexts["검색 결과 00건"].exists)
        XCTAssertTrue(app.staticTexts["주문 후 배송까지 얼마나 걸리나요?"].exists)
        XCTAssertTrue(app.staticTexts["배송지를 변경할 수 있나요?"].exists)
        capture(app, name: "A42r-faq-search-results")
    }

    @MainActor
    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

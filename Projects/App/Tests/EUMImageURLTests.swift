import XCTest
@testable import EumShoppingMall

final class EUMImageURLTests: XCTestCase {
    func testAbsoluteHTTPSURLIsUsed() {
        XCTAssertEqual(
            EUMImageURL.resolve("https://cdn.example.com/products/1.jpg")?.absoluteString,
            "https://cdn.example.com/products/1.jpg"
        )
    }

    func testSchemeRelativeURLBecomesHTTPS() {
        XCTAssertEqual(EUMImageURL.resolve("//cdn.example.com/p.png")?.absoluteString, "https://cdn.example.com/p.png")
    }

    func testRelativeWebPathFallsBackToPlaceholder() {
        XCTAssertNil(EUMImageURL.resolve("/assets/web/promo-forest-v2.webp"))
    }

    func testEmptyAndInsecureValuesFallBackToPlaceholder() {
        XCTAssertNil(EUMImageURL.resolve(nil))
        XCTAssertNil(EUMImageURL.resolve("  "))
        XCTAssertNil(EUMImageURL.resolve("http://cdn.example.com/p.png"))
    }

    func testLocalUploadPathUsesAPIHost() {
        let base = URL(string: "https://api.example.com/")
        XCTAssertEqual(
            EUMImageURL.resolve("/files/abc-123.jpg", apiBaseURL: base)?.absoluteString,
            "https://api.example.com/files/abc-123.jpg"
        )
        XCTAssertNil(EUMImageURL.resolve("/files/abc-123.jpg", apiBaseURL: nil))
    }
}

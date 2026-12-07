import XCTest
@testable import EumShoppingMall

@MainActor
final class ProductDetailLiveContentTests: XCTestCase {
    private let card = HomeProduct(
        id: "1", title: "카드 제목", price: "₩10,000", imageName: nil,
        isFavorite: false, isSoldOut: false, isPriceHidden: false
    )

    private func detail(_ json: String) throws -> APIProductDetail {
        try JSONDecoder().decode(APIProductDetail.self, from: Data(json.utf8))
    }

    private func shipping(fee: Int64, threshold: Int64?, returnFee: Int64?) throws -> APIShippingPolicyResponse {
        let threshold = threshold.map(String.init) ?? "null"
        let returnFee = returnFee.map(String.init) ?? "null"
        let json = """
        {"shippingFee":\(fee),"freeShippingThreshold":\(threshold),"returnShippingFee":\(returnFee),"updatedAt":null}
        """
        return try JSONDecoder().decode(APIShippingPolicyResponse.self, from: Data(json.utf8))
    }

    func testServerValuesReplaceSampleCopyAndSkipBlankRows() throws {
        let server = try detail("""
        {"id":1,"name":"테스트 안전모","brand":"세이프","description":"긴 설명","summary":"한 줄 요약",
         "priceVisible":true,"soldOut":false,"modelName":"EH-310","countryOfOrigin":" ",
         "shippingEstimate":"2일 내 출고","certifications":[{"code":"KCS","label":"KCs 안전인증"}],
         "specifications":[{"label":"재질","value":"ABS"},{"label":"","value":"빈 라벨"}],
         "images":[{"url":"https://cdn.example.com/a.jpg"},{"url":"/assets/web/x.webp"},{"url":"https://cdn.example.com/b.jpg"}]}
        """)
        let content = ProductDetailContent(
            product: card,
            server: server,
            shipping: try shipping(fee: 5000, threshold: 100_000, returnFee: 3000)
        )

        XCTAssertEqual(content.title, "테스트 안전모")
        XCTAssertEqual(content.brand, "세이프")
        XCTAssertEqual(content.description, "한 줄 요약")
        XCTAssertEqual(content.longDescription, "긴 설명")
        XCTAssertEqual(content.certification, "KCs 안전인증")
        XCTAssertEqual(content.specifications.map(\.label), ["모델명", "재질", "제조사"])
        XCTAssertEqual(content.shippingPolicy.delivery, "2일 내 출고 · 배송비 ₩5,000 (₩100,000 이상 무료)")
        XCTAssertEqual(content.shippingPolicy.returnShippingFee, "편도 ₩3,000")
        XCTAssertEqual(
            ProductDetailContent.imageURLs(server).map(\.absoluteString),
            ["https://cdn.example.com/a.jpg", "https://cdn.example.com/b.jpg"]
        )
        XCTAssertEqual(content.detailImageURL?.absoluteString, "https://cdn.example.com/b.jpg")
    }

    func testEmptyServerValuesFallBackWithoutPlaceholders() throws {
        let server = try detail("""
        {"id":1,"name":"  ","brand":"","priceVisible":true,"soldOut":false,"imageUrl":"https://cdn.example.com/main.jpg"}
        """)
        let content = ProductDetailContent(product: card, server: server, shipping: try shipping(fee: 0, threshold: nil, returnFee: 0))

        XCTAssertEqual(content.title, "카드 제목")
        XCTAssertEqual(content.description, "")
        XCTAssertNil(content.longDescription)
        XCTAssertEqual(content.certification, "-")
        XCTAssertTrue(content.specifications.isEmpty)
        XCTAssertEqual(content.shippingPolicy.delivery, "무료 배송")
        XCTAssertEqual(content.shippingPolicy.returnShippingFee, "무료")
        XCTAssertEqual(ProductDetailContent.imageURLs(server).map(\.absoluteString), ["https://cdn.example.com/main.jpg"])
    }

    func testMissingShippingPolicyShowsDash() {
        let policy = ProductShippingPolicy(server: nil, estimate: nil)
        XCTAssertEqual(policy.delivery, "-")
        XCTAssertEqual(policy.returnShippingFee, "-")
    }
}

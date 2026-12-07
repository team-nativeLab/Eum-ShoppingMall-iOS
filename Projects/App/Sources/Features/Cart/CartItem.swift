import Foundation

struct CartItem: Identifiable, Equatable {
    let id: String
    let title: String
    let option: String
    let isSoldOut: Bool
    var quantity: Int
    var isSelected: Bool
    var isQuoteProduct = false
    var price: Int?
    var originalPrice: Int?
    /// Server product photo; nil shows the placeholder.
    var imageURL: URL?

    static let mockItems = [
        CartItem(
            id: "cart-1", title: "세이프가드 ABS 안전모", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: true,
            price: 18_000, originalPrice: 22_000
        ),
        CartItem(id: "cart-2", title: "경량 안전화 4인치", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: true, price: 54_000),
        CartItem(id: "cart-3", title: "분말 소화기 3.3kg", option: "사이즈 L", isSoldOut: true, quantity: 1, isSelected: false, price: 32_000)
    ]

    static let mixedPricingItems = [
        CartItem(
            id: "cart-priced-1", title: "세이프가드 ABS 안전모", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: true,
            price: 18_000, originalPrice: 22_000
        ),
        CartItem(id: "cart-priced-2", title: "경량 안전화 4인치", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: true, price: 54_000),
        CartItem(
            id: "cart-quote-1", title: "코팅 장갑 10켤레", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: false,
            isQuoteProduct: true
        )
    ]

    static let zeroOrderItems = [
        CartItem(
            id: "cart-zero-quote-1", title: "제품명", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: false,
            isQuoteProduct: true
        ),
        CartItem(
            id: "cart-zero-quote-2", title: "제품명", option: "사이즈 L", isSoldOut: false, quantity: 1, isSelected: false,
            isQuoteProduct: true
        )
    ]

    static func wonText(_ amount: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return "₩" + (formatter.string(from: NSNumber(value: amount)) ?? String(amount))
    }
}

/// Server shipping rule (`GET /api/v1/shipping-policy`).
struct CartShippingPolicy: Equatable {
    let fee: Int
    let freeShippingThreshold: Int?

    init(fee: Int, freeShippingThreshold: Int?) {
        self.fee = fee
        self.freeShippingThreshold = freeShippingThreshold
    }

    init(_ response: APIShippingPolicyResponse) {
        fee = Int(response.shippingFee)
        freeShippingThreshold = response.freeShippingThreshold.map { Int($0) }
    }
}

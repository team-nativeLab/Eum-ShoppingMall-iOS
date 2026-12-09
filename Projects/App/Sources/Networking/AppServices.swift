import Foundation

/// App-wide server access: one API client and one token session built from `EUM_API_BASE_URL`.
@MainActor
final class AppServices {
    static let shared = AppServices()

    let api: ShoppingMallAPI?
    let authSession: AppAuthSession?

    private init() {
        let api = try? ShoppingMallAPI()
        self.api = api
        authSession = api.map { AppAuthSession(api: $0.appAuthentication) }
    }

    func login(email: String, password: String) async throws {
        #if DEBUG
        if let stubbed = Self.stubbedLoginResult() {
            try stubbed.get()
            return
        }
        #endif
        guard let authSession else {
            throw APIClientError.missingBaseURL
        }
        try await authSession.login(email: email, password: password)
    }

    func catalogProduct(id: Int64) async throws -> APIProductDetail {
        guard let api else { throw APIClientError.missingBaseURL }
        return try await api.catalog.product(id: id)
    }

    func shippingPolicy() async throws -> APIShippingPolicyResponse {
        guard let api else { throw APIClientError.missingBaseURL }
        return try await api.storefront.shippingPolicy()
    }

    func companyInfo() async throws -> APICompanyInfo {
        guard let api else { throw APIClientError.missingBaseURL }
        return try await api.discovery.company()
    }

    func relatedProducts(productID: Int64) async throws -> [APIProductSummary] {
        guard let api else { throw APIClientError.missingBaseURL }
        return try await api.discovery.relatedProducts(productID: productID, limit: 10)
    }

    /// Latest reviews for the product detail preview.
    func latestReviews(productID: Int64, size: Int) async throws -> [APIProductReviewResponse] {
        guard let api else { throw APIClientError.missingBaseURL }
        return try await api.reviews.reviews(productID: productID, sort: "latest", size: size).content
    }

    func updateMyProfile(name: String, phone: String?) async throws -> APIMemberProfile {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        let profile = try await authSession.authorized { token in
            try await api.member.updateProfile(name: name, phone: phone, accessToken: token)
        }
        await AccountStore.shared.reload()
        return profile
    }

    func myWithdrawalCheck() async throws -> APIWithdrawalCheck {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.member.withdrawalCheck(accessToken: token)
        }
    }

    /// Withdraws the member, then clears the local session (the server already signed out every device).
    func withdrawMe(password: String?, reason: String, reasonDetail: String?) async throws {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        try await authSession.authorized { token in
            try await api.member.withdraw(
                password: password,
                reason: String(reason.prefix(50)),
                reasonDetail: reasonDetail.map { String($0.prefix(500)) },
                accessToken: token
            )
        }
        await AccountStore.shared.logout()
    }

    func myReviewableItems() async throws -> [APIReviewableItemResponse] {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.reviews.reviewableItems(accessToken: token)
        }
    }

    func createReview(productID: Int64, request: APIProductReviewCreateRequest) async throws {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        _ = try await authSession.authorized { token in
            try await api.reviews.createReview(productID: productID, body: request, accessToken: token)
        }
    }

    func changeMyPassword(currentPassword: String, newPassword: String) async throws {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        try await authSession.authorized { token in
            try await api.member.changePassword(
                currentPassword: currentPassword,
                newPassword: newPassword,
                accessToken: token
            )
        }
    }

    func myAddresses() async throws -> [APIMemberAddressResponse] {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.addresses.addresses(accessToken: token)
        }
    }

    func saveMyAddress(_ request: APIMemberAddressRequest, addressID: Int64?) async throws -> APIMemberAddressResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            if let addressID {
                return try await api.addresses.updateAddress(addressID: addressID, body: request, accessToken: token)
            }
            return try await api.addresses.createAddress(body: request, accessToken: token)
        }
    }

    func deleteMyAddress(id: Int64) async throws {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        _ = try await authSession.authorized { token in
            try await api.addresses.deleteAddress(addressID: id, accessToken: token)
        }
    }

    func myCart() async throws -> APICartResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in try await api.cart.cart(accessToken: token) }
    }

    /// POST /api/v1/orders — one Idempotency-Key per order attempt so a double tap creates one order.
    func createMyOrder(
        items: [APIOrderItemRequest],
        delivery: APIOrderDeliveryRequest,
        idempotencyKey: String
    ) async throws -> APIOrderCreateResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.orders.createOrder(items: items, delivery: delivery, idempotencyKey: idempotencyKey, accessToken: token)
        }
    }

    /// POST /api/v1/payments/confirm — approves the Toss payment the payment window returned.
    func confirmMyPayment(paymentKey: String, orderNo: String, amount: Int64) async throws -> APIOrderDetail {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.orders.confirmPayment(paymentKey: paymentKey, orderID: orderNo, amount: amount, accessToken: token)
        }
    }

    /// POST /api/v1/quotes — guests may submit too; a signed-in member's quote shows up in 내 견적 문의.
    func submitQuote(_ quote: APIQuoteCreateRequest) async throws -> APIQuote {
        guard let api else { throw APIClientError.missingBaseURL }
        if let authSession, await authSession.isSignedIn {
            return try await authSession.authorized { token in try await api.quotes.create(quote, accessToken: token) }
        }
        return try await api.quotes.create(quote)
    }

    /// GET /api/v1/quotes — quotes the member submitted while signed in, newest first.
    func myQuotes() async throws -> [APIQuote] {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.quotes.myQuotes(page: 0, size: 50, accessToken: token).content
        }
    }

    /// POST /api/v1/support/inquiries — a signed-in member's inquiry shows up in 1:1 문의 내역.
    func submitInquiry(_ inquiry: APIInquiryCreateRequest) async throws -> APIInquiry {
        guard let api else { throw APIClientError.missingBaseURL }
        if let authSession, await authSession.isSignedIn {
            return try await authSession.authorized { token in try await api.support.submitInquiry(inquiry, accessToken: token) }
        }
        return try await api.support.submitInquiry(inquiry)
    }

    /// GET /api/v1/support/inquiries — the member's 1:1 inquiries.
    func myInquiries() async throws -> [APIInquiry] {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.support.myInquiries(page: 0, size: 50, accessToken: token).content
        }
    }

    func addMyCartItem(skuID: Int64, quantity: Int) async throws -> APICartResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.cart.addItem(skuID: skuID, quantity: quantity, accessToken: token)
        }
    }

    func updateMyCartItem(skuID: Int64, quantity: Int? = nil, selected: Bool? = nil) async throws -> APICartResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.cart.updateItem(skuID: skuID, quantity: quantity, selected: selected, accessToken: token)
        }
    }

    func removeMyCartItem(skuID: Int64) async throws -> APICartResponse {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in
            try await api.cart.removeItem(skuID: skuID, accessToken: token)
        }
    }

    func myOrders() async throws -> APIPage<APIOrderSummary> {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in try await api.orders.orders(accessToken: token) }
    }

    func myOrder(orderNo: String) async throws -> APIOrderDetail {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in try await api.orders.order(orderNo: orderNo, accessToken: token) }
    }

    func cancelMyOrder(orderNo: String) async throws -> APIOrderDetail {
        guard let api, let authSession else { throw APIClientError.missingBaseURL }
        return try await authSession.authorized { token in try await api.orders.cancelOrder(orderNo: orderNo, accessToken: token) }
    }

    #if DEBUG
    /// UI tests pass `-ui-test-auth-failure <code>` or `-ui-test-auth-success` to stay off the live server.
    private static func stubbedLoginResult(arguments: [String] = ProcessInfo.processInfo.arguments) -> Result<Void, Error>? {
        if arguments.contains("-ui-test-auth-success") {
            return .success(())
        }
        guard let index = arguments.firstIndex(of: "-ui-test-auth-failure") else { return nil }
        let code = arguments.indices.contains(index + 1) ? arguments[index + 1] : "LOGIN_FAILED"
        let status = code == "LOGIN_LOCKED" ? 429 : (code == "CAPTCHA_REQUIRED" ? 400 : 401)
        return .failure(APIClientError.httpFailure(statusCode: status, payload: APIErrorPayload(code: code, message: nil, errors: nil)))
    }
    #endif
}

import Combine
import Foundation

@MainActor
final class CartViewModel: ObservableObject {
    @Published private(set) var items: [CartItem]
    @Published private(set) var shippingPolicy: CartShippingPolicy?
    @Published private(set) var errorMessage: String?
    /// Hides the guest "save your cart" notice once a member session exists.
    @Published private(set) var isSignedIn = false

    private let usesLocalSamples: Bool

    init(items: [CartItem]? = nil, usesLocalSamples: Bool? = nil) {
        let useSamples = usesLocalSamples ?? (items != nil || CatalogRepository.usesLocalSamples)
        self.usesLocalSamples = useSamples
        self.items = items ?? (useSamples ? CartItem.mockItems : [])
    }

    /// Shipping fee under the server policy: charged below the free-shipping threshold, free for an empty order.
    var shippingFee: Int {
        guard let shippingPolicy, orderTotal > 0 else { return 0 }
        if let threshold = shippingPolicy.freeShippingThreshold, orderTotal >= threshold { return 0 }
        return shippingPolicy.fee
    }

    var paymentTotal: Int { orderTotal + shippingFee }

    func applyShippingPolicy(_ policy: CartShippingPolicy) {
        shippingPolicy = policy
    }

    /// Loads `GET /api/v1/shipping-policy`. Local sample runs keep the Figma totals (free shipping).
    func loadShippingPolicy() async {
        guard !CatalogRepository.usesLocalSamples, let storefront = AppServices.shared.api?.storefront,
              let response = try? await storefront.shippingPolicy() else { return }
        applyShippingPolicy(CartShippingPolicy(response))
    }

    func loadCart() async {
        guard !usesLocalSamples else { return }
        isSignedIn = await AppServices.shared.authSession?.isSignedIn ?? false
        do {
            apply(try await AppServices.shared.myCart())
            errorMessage = nil
        } catch {
            errorMessage = Self.message(for: error, fallback: "장바구니를 불러오지 못했습니다.")
        }
    }

    /// Selected, orderable, priced items for `CheckoutSession` (quote-only and sold-out items are excluded).
    var checkoutLines: [CheckoutLine] {
        items.compactMap { item in
            guard item.isSelected, !item.isSoldOut, !item.isQuoteProduct,
                  let skuID = Int64(item.id), let price = item.price else { return nil }
            return CheckoutLine(skuID: skuID, title: item.title, option: item.option, quantity: item.quantity, unitPrice: price)
        }
    }

    var selectedCount: Int {
        items.filter(\.isSelected).count
    }

    var selectionItemCount: Int {
        items.filter { !$0.isQuoteProduct }.count
    }

    var quoteItemCount: Int {
        items.filter(\.isQuoteProduct).count
    }

    /// Items left out of the order (price on request or sold out).
    var excludedItemCount: Int {
        items.filter { $0.isQuoteProduct || $0.isSoldOut }.count
    }

    /// Sum of the selected, orderable items.
    var orderTotal: Int {
        items
            .filter { $0.isSelected && !$0.isSoldOut && !$0.isQuoteProduct }
            .reduce(0) { $0 + ($1.price ?? 0) * $1.quantity }
    }

    var allAvailableItemsSelected: Bool {
        let availableItems = items.filter { !$0.isSoldOut && !$0.isQuoteProduct }
        return !availableItems.isEmpty && availableItems.allSatisfy(\.isSelected)
    }

    func toggleSelection(itemID: String) async -> String? {
        guard let index = items.firstIndex(where: { $0.id == itemID }),
              !items[index].isSoldOut,
              !items[index].isQuoteProduct else { return nil }
        let selected = !items[index].isSelected
        guard !usesLocalSamples else {
            items[index].isSelected = selected
            return nil
        }
        return await update(itemID: itemID, selected: selected)
    }

    func toggleSelectAll() async -> String? {
        let shouldSelect = !allAvailableItemsSelected
        guard !usesLocalSamples else {
            items = items.map { item in
                var updated = item
                if !updated.isSoldOut && !updated.isQuoteProduct { updated.isSelected = shouldSelect }
                return updated
            }
            return nil
        }
        for item in items where !item.isSoldOut && !item.isQuoteProduct && item.isSelected != shouldSelect {
            if let error = await update(itemID: item.id, selected: shouldSelect) { return error }
        }
        return nil
    }

    func removeSelected() async -> String? {
        guard !usesLocalSamples else {
            items.removeAll(where: \.isSelected)
            return nil
        }
        for item in items where item.isSelected {
            if let error = await removeRemote(itemID: item.id) { return error }
        }
        return nil
    }

    func remove(itemID: String) async -> String? {
        guard !usesLocalSamples else {
            items.removeAll { $0.id == itemID }
            return nil
        }
        return await removeRemote(itemID: itemID)
    }

    func changeQuantity(itemID: String, by delta: Int) async -> String? {
        guard let index = items.firstIndex(where: { $0.id == itemID }), !items[index].isSoldOut else { return nil }
        let quantity = max(1, items[index].quantity + delta)
        guard !usesLocalSamples else {
            items[index].quantity = quantity
            return nil
        }
        return await update(itemID: itemID, quantity: quantity)
    }

    private func update(itemID: String, quantity: Int? = nil, selected: Bool? = nil) async -> String? {
        guard let skuID = Int64(itemID) else { return "장바구니 상품 ID가 올바르지 않습니다." }
        do {
            apply(try await AppServices.shared.updateMyCartItem(skuID: skuID, quantity: quantity, selected: selected))
            errorMessage = nil
            return nil
        } catch {
            let message = Self.message(for: error, fallback: "장바구니를 변경하지 못했습니다.")
            errorMessage = message
            return message
        }
    }

    private func removeRemote(itemID: String) async -> String? {
        guard let skuID = Int64(itemID) else { return "장바구니 상품 ID가 올바르지 않습니다." }
        do {
            apply(try await AppServices.shared.removeMyCartItem(skuID: skuID))
            errorMessage = nil
            return nil
        } catch {
            let message = Self.message(for: error, fallback: "장바구니 상품을 삭제하지 못했습니다.")
            errorMessage = message
            return message
        }
    }

    private func apply(_ response: APICartResponse) {
        items = (response.items ?? []).compactMap { item in
            guard let skuID = item.skuId else { return nil }
            let isUnavailable = item.priceVisible && item.status?.uppercased() != "ORDERABLE"
            return CartItem(
                id: String(skuID),
                title: item.productName ?? "상품명 없음",
                option: item.optionName ?? "옵션 없음",
                isSoldOut: isUnavailable,
                quantity: item.quantity,
                isSelected: item.selected,
                isQuoteProduct: !item.priceVisible,
                price: item.price.map(Int.init),
                imageURL: EUMImageURL.resolve(item.imageUrl)
            )
        }
    }

    private static func message(for error: Error, fallback: String) -> String {
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message, !message.isEmpty {
            return message
        }
        if error is AppAuthSessionError { return "장바구니를 이용하려면 로그인해 주세요." }
        if error is URLError { return "네트워크 연결을 확인한 뒤 다시 시도해 주세요." }
        return fallback
    }
}

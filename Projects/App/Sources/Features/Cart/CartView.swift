import SwiftUI

@MainActor
final class CartViewModel: ObservableObject {
    @Published private(set) var items: [CartItem]

    @Published private(set) var shippingPolicy: CartShippingPolicy?

    init(items: [CartItem] = CartItem.mockItems) {
        self.items = items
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

    func toggleSelection(itemID: String) {
        guard let index = items.firstIndex(where: { $0.id == itemID }),
              !items[index].isSoldOut,
              !items[index].isQuoteProduct else { return }
        items[index].isSelected.toggle()
    }

    func toggleSelectAll() {
        let shouldSelect = !allAvailableItemsSelected
        items = items.map { item in
            var updated = item
            if !updated.isSoldOut && !updated.isQuoteProduct { updated.isSelected = shouldSelect }
            return updated
        }
    }

    func removeSelected() {
        items.removeAll(where: \.isSelected)
    }

    func remove(itemID: String) {
        items.removeAll { $0.id == itemID }
    }

    func changeQuantity(itemID: String, by delta: Int) {
        guard let index = items.firstIndex(where: { $0.id == itemID }), !items[index].isSoldOut else { return }
        items[index].quantity = max(1, items[index].quantity + delta)
    }
}

struct CartView: View {
    enum Presentation: Equatable {
        case standard
        case mixedPricing
        case zeroOrder
    }

    /// Debug-only cart states for Figma A-07h (mixed pricing) and A-07h2 (nothing orderable).
    private static var debugPresentation: Presentation {
        if DebugLaunchState.matches("A-07h") { return .mixedPricing }
        if DebugLaunchState.matches("A-07h2") { return .zeroOrder }
        return .standard
    }

    @StateObject private var viewModel: CartViewModel
    @State private var presentedMessage: String?

    let cartCount: Int
    let presentation: Presentation
    let onSelectTab: (EUMTabBar.Tab) -> Void
    let onCheckout: () -> Void
    let onProductTap: (CartItem) -> Void
    let onQuoteRequest: (CartItem) -> Void

    init(
        cartCount: Int,
        presentation: Presentation = .standard,
        onSelectTab: @escaping (EUMTabBar.Tab) -> Void,
        onCheckout: @escaping () -> Void,
        onProductTap: @escaping (CartItem) -> Void,
        onQuoteRequest: @escaping (CartItem) -> Void
    ) {
        self.cartCount = cartCount
        let presentation = presentation == .standard ? Self.debugPresentation : presentation
        self.presentation = presentation
        self.onSelectTab = onSelectTab
        self.onCheckout = onCheckout
        self.onProductTap = onProductTap
        self.onQuoteRequest = onQuoteRequest
        let items: [CartItem]
        switch presentation {
        case .standard: items = CartItem.mockItems
        case .mixedPricing: items = CartItem.mixedPricingItems
        case .zeroOrder: items = CartItem.zeroOrderItems
        }
        _viewModel = StateObject(wrappedValue: CartViewModel(items: items))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            cartContent
            bottomArea
            EUMTabBar(
                selectedTab: .cart,
                cartCount: presentation == .zeroOrder ? viewModel.items.count : cartCount,
                onSelect: onSelectTab
            )
        }
        .task { await viewModel.loadShippingPolicy() }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .alert("안내", isPresented: Binding(
            get: { presentedMessage != nil },
            set: { if !$0 { presentedMessage = nil } }
        )) {
            Button("확인", role: .cancel) { presentedMessage = nil }
        } message: {
            Text(presentedMessage ?? "")
        }
    }

    private var topBar: some View {
        ZStack {
            Text("장바구니")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)

            HStack {
                Spacer()
                Button {
                    onSelectTab(.search)
                } label: {
                    Image("DesignSearch")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("상품 검색")
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
    }

    private var cartContent: some View {
        ScrollView {
            VStack(spacing: presentation == .standard ? 16 : 0) {
                if presentation == .standard {
                    CartGuestNotice()
                        .padding(.horizontal, EUMSpacing.homeContentInset)
                        .padding(.top, 20)
                }
                selectionBar

                if presentation == .mixedPricing {
                    groupHeader(title: "주문 가능 상품 (\(viewModel.selectionItemCount))")
                }

                VStack(spacing: 0) {
                    ForEach(orderedItems) { item in
                        CartItemRow(
                            item: item,
                            onToggleSelection: { viewModel.toggleSelection(itemID: item.id) },
                            onQuantityChange: { viewModel.changeQuantity(itemID: item.id, by: $0) },
                            onRemove: { viewModel.remove(itemID: item.id) },
                            onOptionChange: { onProductTap(item) },
                            onProductTap: { onProductTap(item) }
                        )
                    }
                }

                if presentation != .standard {
                    CartQuoteGroupHeader(
                        count: viewModel.excludedItemCount,
                        onQuoteRequest: {
                            if let quoteItem = viewModel.items.first(where: \.isQuoteProduct) {
                                onQuoteRequest(quoteItem)
                            }
                        }
                    )
                    ForEach(viewModel.items.filter(\.isQuoteProduct)) { quoteItem in
                        CartItemRow(
                            item: quoteItem,
                            onToggleSelection: { viewModel.toggleSelection(itemID: quoteItem.id) },
                            onQuantityChange: { viewModel.changeQuantity(itemID: quoteItem.id, by: $0) },
                            onRemove: { viewModel.remove(itemID: quoteItem.id) },
                            onOptionChange: { onProductTap(quoteItem) },
                            onProductTap: { onProductTap(quoteItem) }
                        )
                    }
                }

                if !viewModel.items.isEmpty {
                    priceSummary.padding(.top, presentation == .mixedPricing ? 16 : 0)
                }
            }
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var orderedItems: [CartItem] {
        viewModel.items.filter { !$0.isQuoteProduct }
    }

    private func groupHeader(title: String) -> some View {
        Text(title)
            .font(EUMTypography.labelLarge)
            .tracking(-0.16)
            .foregroundStyle(EUMColor.text1SwiftUI)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, EUMSpacing.homeContentInset)
            .padding(.top, 24)
            .padding(.bottom, 12)
    }

    private var selectionBar: some View {
        HStack(spacing: 8) {
            Button(action: viewModel.toggleSelectAll) {
                HStack(spacing: 8) {
                    CartCheckbox(
                        isSelected: viewModel.allAvailableItemsSelected,
                        isDisabled: viewModel.selectionItemCount == 0
                    )
                    Text("전체 선택 (\(viewModel.selectedCount)/\(viewModel.selectionItemCount))")
                        .font(EUMTypography.labelMedium)
                        .tracking(-0.07)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectionItemCount == 0)
            .accessibilityLabel("전체 선택, \(viewModel.selectedCount)개 선택됨")

            Spacer()

            Button("선택 삭제") {
                viewModel.removeSelected()
            }
            .font(EUMTypography.bodySmall)
            .tracking(-0.07)
            .foregroundStyle(EUMColor.text2SwiftUI)
            .buttonStyle(.plain)
            .disabled(viewModel.selectedCount == 0)
        }
        .padding(.horizontal, EUMSpacing.homeContentInset)
        .frame(height: 56)
        .overlay(alignment: .bottom) {
            Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1)
        }
    }

    private var priceSummary: some View {
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                summaryRow(title: "상품금액", value: CartItem.wonText(viewModel.orderTotal))
                summaryRow(title: "배송비", value: CartItem.wonText(viewModel.shippingFee))
            }

            Rectangle()
                .fill(EUMColor.lineSwiftUI)
                .frame(height: 1)

            HStack {
                Text("결제예정금액")
                    .font(EUMTypography.labelLarge)
                    .tracking(-0.08)
                Spacer()
                Text(CartItem.wonText(viewModel.paymentTotal))
                    .font(.custom(EUMFontName.bold, size: 24, relativeTo: .title))
                    .tracking(-0.36)
            }
            .foregroundStyle(EUMColor.text1SwiftUI)
        }
        .padding(20)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.large))
        .overlay(RoundedRectangle(cornerRadius: EUMRadius.large).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
        .padding(.horizontal, EUMSpacing.homeContentInset)
    }

    private func summaryRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(EUMTypography.bodySmall)
                .tracking(-0.07)
                .foregroundStyle(EUMColor.text2SwiftUI)
            Spacer()
            Text(value)
                .font(EUMTypography.bodySmall)
                .tracking(-0.07)
                .foregroundStyle(EUMColor.text1SwiftUI)
        }
    }

    private var bottomArea: some View {
        VStack(spacing: 0) {
            if presentation != .standard && viewModel.excludedItemCount > 0 {
                // Figma HF/NoticeInline (danger) above the bottom CTA.
                HStack(spacing: 8) {
                    Image("LoginInfo")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)
                    Text("가격 문의·품절 상품 \(viewModel.excludedItemCount)개는 주문에서 제외됩니다.")
                        .font(EUMTypography.bodySmall)
                        .tracking(-0.07)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(EUMColor.dangerSwiftUI)
                .padding(.horizontal, EUMSpacing.homeContentInset)
                .padding(.vertical, 10)
                .background(EUMColor.dangerBackgroundSwiftUI)
            }
            EUMButton(title: bottomActionTitle, size: .large) {
                if presentation == .zeroOrder {
                    presentedMessage = "견적 문의는 로그인 후 이용할 수 있어요."
                } else {
                    onCheckout()
                }
            }
            .disabled(presentation == .zeroOrder ? viewModel.quoteItemCount == 0 : viewModel.selectedCount == 0)
            .padding(.horizontal, EUMSpacing.homeContentInset)
            .padding(.vertical, 12)
        }
        .background(EUMColor.backgroundSwiftUI)
        .overlay(alignment: .top) {
            Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1)
        }
    }

    private var bottomActionTitle: String {
        if presentation == .zeroOrder {
            return "담은 상품으로 견적 문의 (\(viewModel.quoteItemCount))"
        }
        return "\(CartItem.wonText(viewModel.paymentTotal)) 주문하기 (\(viewModel.selectedCount))"
    }
}

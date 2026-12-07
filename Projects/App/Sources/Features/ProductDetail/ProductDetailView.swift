import SwiftUI

@MainActor
final class ProductDetailViewModel: ObservableObject {
    enum Tab: String, CaseIterable, Identifiable {
        case information = "정보"
        case shipping = "배송·교환"
        case reviews = "리뷰"
        case inquiries = "문의"

        var id: String { rawValue }

        func title(reviewCount: Int) -> String {
            switch self {
            case .reviews: "리뷰 (\(reviewCount))"
            case .inquiries: "문의 (0)"
            default: rawValue
            }
        }
    }

    @Published var selectedTab: Tab = .information
    @Published var isFavorite: Bool
    @Published var isDetailExpanded = false
    @Published var showCartConfirmation = false
    @Published var isOptionsPresented = DebugLaunchState.matches("A-05s", "A-05sh")
    @Published private(set) var productOptions: [ProductOptionChoice] = []
    @Published var cartErrorMessage: String?
    @Published private(set) var isAddingToCart = false
    @Published private(set) var imageURLs: [URL] = []
    /// Server-backed detail (real runs); nil until loaded.
    @Published private(set) var content: ProductDetailContent?
    @Published private(set) var relatedProducts: [HomeProduct] = []

    init(isFavorite: Bool) {
        self.isFavorite = isFavorite
    }

    /// Loads the product detail, its options, and the store shipping policy for real runs.
    func load(product card: HomeProduct) async {
        guard !CatalogRepository.usesLocalSamples, let productID = Int64(card.id) else { return }
        do {
            async let shipping = try? AppServices.shared.shippingPolicy()
            async let related = try? AppServices.shared.relatedProducts(productID: productID)
            async let reviews = try? AppServices.shared.latestReviews(productID: productID, size: 2)
            let product = try await AppServices.shared.catalogProduct(id: productID)
            imageURLs = ProductDetailContent.imageURLs(product)
            var loaded = ProductDetailContent(product: card, server: product, shipping: await shipping)
            loaded.reviews = (await reviews ?? []).map(ProductDetailReview.init(server:))
            content = loaded
            relatedProducts = (await related ?? []).map(HomeProduct.init(summary:))
            productOptions = (product.skus ?? []).compactMap { sku in
                guard let id = sku.id, let name = sku.optionName, !name.isEmpty else { return nil }
                return ProductOptionChoice(skuID: id, name: name, price: sku.price, isSoldOut: sku.soldOut)
            }
        } catch {
            cartErrorMessage = "상품 옵션을 불러오지 못했습니다. \(error.localizedDescription)"
        }
    }

    func addToCart(_ selections: [ProductOptionSelection]) async -> Bool {
        guard !CatalogRepository.usesLocalSamples else {
            showCartConfirmation = true
            return true
        }
        guard !selections.isEmpty, selections.allSatisfy({ $0.skuID != nil }) else {
            cartErrorMessage = "구매 가능한 상품 옵션을 선택해 주세요."
            return false
        }
        isAddingToCart = true
        defer { isAddingToCart = false }
        do {
            for selection in selections {
                guard let skuID = selection.skuID else { continue }
                _ = try await AppServices.shared.addMyCartItem(skuID: skuID, quantity: selection.quantity)
            }
            showCartConfirmation = true
            return true
        } catch {
            cartErrorMessage = "장바구니에 담지 못했습니다. \(error.localizedDescription)"
            return false
        }
    }
}

struct ProductDetailView: View {
    @StateObject private var viewModel: ProductDetailViewModel

    let product: HomeProduct
    private let placeholderDetail: ProductDetailContent
    let onBack: () -> Void
    let onQuoteTap: () -> Void
    let onOpenCart: () -> Void
    let onPurchase: () -> Void
    let onRelatedProductTap: (HomeProduct) -> Void
    let onProductInquiry: () -> Void
    let onShowAllReviews: () -> Void
    let onShippingDetails: () -> Void

    init(
        product: HomeProduct,
        onBack: @escaping () -> Void,
        onQuoteTap: @escaping () -> Void,
        onOpenCart: @escaping () -> Void,
        onPurchase: @escaping () -> Void,
        onRelatedProductTap: @escaping (HomeProduct) -> Void,
        onProductInquiry: @escaping () -> Void,
        onShowAllReviews: @escaping () -> Void,
        onShippingDetails: @escaping () -> Void
    ) {
        self.product = product
        placeholderDetail = ProductDetailContent(product: product)
        self.onBack = onBack
        self.onQuoteTap = onQuoteTap
        self.onOpenCart = onOpenCart
        self.onPurchase = onPurchase
        self.onRelatedProductTap = onRelatedProductTap
        self.onProductInquiry = onProductInquiry
        self.onShowAllReviews = onShowAllReviews
        self.onShippingDetails = onShippingDetails
        _viewModel = StateObject(wrappedValue: ProductDetailViewModel(isFavorite: product.isFavorite))
    }

    private var detail: ProductDetailContent { viewModel.content ?? placeholderDetail }

    var body: some View {
        VStack(spacing: 0) {
            topBar

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        gallery
                        ProductDetailSummaryView(product: product, detail: detail)

                        Section {
                            detailSections
                        } header: {
                            detailTabs { tab in
                                viewModel.selectedTab = tab
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    proxy.scrollTo(tabScrollTarget(tab), anchor: .top)
                                }
                            }
                        }

                        relatedSection
                            .id("related")
                    }
                }
                .scrollIndicators(.hidden)
            }

            buyBar
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .alert("장바구니에 담았습니다.", isPresented: $viewModel.showCartConfirmation) {
            Button("확인", role: .cancel) {}
        }
        .alert("장바구니 오류", isPresented: Binding(
            get: { viewModel.cartErrorMessage != nil },
            set: { if !$0 { viewModel.cartErrorMessage = nil } }
        )) {
            Button("확인", role: .cancel) { viewModel.cartErrorMessage = nil }
        } message: {
            Text(viewModel.cartErrorMessage ?? "")
        }
        .task { await viewModel.load(product: product) }
        .overlay {
            if viewModel.isOptionsPresented {
                ZStack(alignment: .bottom) {
                    Button {
                        viewModel.isOptionsPresented = false
                    } label: {
                        EUMColor.text1SwiftUI.opacity(0.48)
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("옵션 창 닫기")

                    ProductOptionsSheet(
                        onDismiss: { viewModel.isOptionsPresented = false },
                        onAddToCart: { selections in await viewModel.addToCart(selections) },
                        onPrimaryAction: { selections in
                            viewModel.isOptionsPresented = false
                            if product.isPriceHidden {
                                onQuoteTap()
                            } else {
                                CheckoutSession.shared.start(lines: checkoutLines(for: selections))
                                onPurchase()
                            }
                        },
                        isPriceHidden: product.isPriceHidden,
                        options: CatalogRepository.usesLocalSamples ? nil : viewModel.productOptions,
                        fallbackPrice: product.priceAmount.map(Int64.init)
                    )
                    .transition(.move(edge: .bottom))
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .animation(.easeOut(duration: 0.2), value: viewModel.isOptionsPresented)
    }

    /// "바로 구매" lines from the options sheet: SKU, option name and server price for each choice.
    private func checkoutLines(for selections: [ProductOptionSelection]) -> [CheckoutLine] {
        selections.compactMap { selection in
            guard let skuID = selection.skuID,
                  let option = viewModel.productOptions.first(where: { $0.skuID == skuID }),
                  let price = option.price ?? product.priceAmount.map(Int64.init) else { return nil }
            return CheckoutLine(
                skuID: skuID,
                title: product.title,
                option: option.name,
                quantity: selection.quantity,
                unitPrice: Int(price)
            )
        }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            Button(action: onBack) {
                Image("ProductDetailBack")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("뒤로 가기")
            .accessibilityIdentifier("product-detail-back")

            Spacer()

            ShareLink(item: product.title) {
                Image("ProductDetailShare")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("공유")

            Button(action: onOpenCart) {
                Image("ProductDetailCart")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("장바구니")
        }
        .padding(.horizontal, 8)
        .frame(height: 56)
        .background(EUMColor.backgroundSubtleSwiftUI)
    }

    private var gallery: some View {
        ProductDetailGallery(
            urls: viewModel.imageURLs.isEmpty ? [product.imageURL].compactMap { $0 } : viewModel.imageURLs,
            showsSampleCounter: CatalogRepository.usesLocalSamples
        )
    }

    private func detailTabs(onSelect: @escaping (ProductDetailViewModel.Tab) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(ProductDetailViewModel.Tab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 0) {
                        Text(tab.title(reviewCount: detail.reviewCount))
                            .font(EUMTypography.labelMedium)
                            .tracking(-0.07)
                            .foregroundStyle(tab == viewModel.selectedTab ? EUMColor.text1SwiftUI : EUMColor.text3SwiftUI)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)

                        Rectangle()
                            .fill(tab == viewModel.selectedTab ? EUMColor.text1SwiftUI : .clear)
                            .frame(height: tab == viewModel.selectedTab ? 2 : 1)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == viewModel.selectedTab ? .isSelected : [])
            }
        }
        .background(EUMColor.backgroundSwiftUI)
        .overlay(alignment: .top) { EUMColor.lineSwiftUI.frame(height: 1) }
        .overlay(alignment: .bottom) { EUMColor.lineSwiftUI.frame(height: 1) }
    }

    private var detailSections: some View {
        ProductDetailSections(
            detail: detail,
            isDetailExpanded: $viewModel.isDetailExpanded,
            onQuoteTap: onQuoteTap,
            onProductInquiry: onProductInquiry,
            onShowAllReviews: onShowAllReviews,
            onShippingDetails: onShippingDetails
        )
    }

    private var relatedSection: some View {
        ProductDetailRelatedSection(liveProducts: viewModel.relatedProducts, onProductTap: onRelatedProductTap)
    }

    private var buyBar: some View {
        VStack(spacing: 0) {
            if product.isPriceHidden {
                HStack(spacing: 8) {
                    Image("ProductDetailInfo")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                        .foregroundStyle(EUMColor.dangerSwiftUI)
                    Text("가격 문의 상품은 견적 문의로 구매할 수 있습니다.")
                        .font(EUMTypography.bodySmall)
                        .tracking(-0.07)
                        .foregroundStyle(EUMColor.dangerSwiftUI)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(EUMColor.dangerBackgroundSwiftUI)
            }

            HStack(spacing: 8) {
                Button {
                    viewModel.isFavorite.toggle()
                } label: {
                    Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(viewModel.isFavorite ? EUMColor.heartActiveSwiftUI : EUMColor.text1SwiftUI)
                        .frame(width: 56, height: 56)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(EUMColor.lineStrongSwiftUI, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.isFavorite ? "찜 취소" : "찜하기")

                if product.isPriceHidden {
                    EUMButton(title: "장바구니 담기", size: .large) {
                        viewModel.isOptionsPresented = true
                    }

                    EUMButton(title: "견적 문의", kind: .secondary, size: .large) {
                        viewModel.isOptionsPresented = true
                    }
                } else {
                    EUMButton(title: "장바구니 담기", kind: .secondary, size: .large) {
                        viewModel.isOptionsPresented = true
                    }

                    EUMButton(title: "바로 구매", size: .large) {
                        viewModel.isOptionsPresented = true
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .overlay(alignment: .top) { EUMColor.lineSwiftUI.frame(height: 1) }
        }
        .background(EUMColor.backgroundSwiftUI.ignoresSafeArea(edges: .bottom))
    }

    private func tabScrollTarget(_ tab: ProductDetailViewModel.Tab) -> String {
        switch tab {
        case .information: "information"
        case .shipping: "shipping"
        case .reviews: "reviews"
        case .inquiries: "inquiries"
        }
    }
}

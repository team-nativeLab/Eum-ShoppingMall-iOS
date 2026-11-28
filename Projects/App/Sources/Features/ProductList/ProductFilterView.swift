import SwiftUI

struct ProductListFilter: Equatable {
    /// Figma A-48 price chips. No chip selected means every price.
    enum PriceRange: String, CaseIterable, Identifiable {
        case under10Thousand = "1만원 미만"
        case from10To30Thousand = "1~3만원"
        case over30Thousand = "3만원 이상"

        var id: String { rawValue }

        func includes(_ amount: Int?) -> Bool {
            guard let amount else { return true }
            switch self {
            case .under10Thousand: return amount < 10_000
            case .from10To30Thousand: return (10_000..<30_000).contains(amount)
            case .over30Thousand: return amount >= 30_000
            }
        }
    }

    enum Stock: String, CaseIterable, Identifiable {
        case all = "전체"
        case inStock = "재고 있음"
        case soldOut = "품절 상품"

        var id: String { rawValue }
    }

    var category = "전체"
    var priceRange: PriceRange?
    var sort: ProductListViewModel.SortOption = .recommended
    var brand: String = "전체"
    var shippingType: ProductShippingType?
    var stock: Stock = .all

    func includes(_ product: HomeProduct) -> Bool {
        (priceRange?.includes(product.priceAmount) ?? true) &&
            (brand == "전체" || product.brand == brand) &&
            (shippingType == nil || product.shippingType == shippingType) &&
            (stock == .all || (stock == .inStock ? !product.isSoldOut : product.isSoldOut))
    }
}

struct ProductFilterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var filter: ProductListFilter

    let categories: [String]
    let onApply: (ProductListFilter) -> Void

    init(filter: ProductListFilter, categories: [String], onApply: @escaping (ProductListFilter) -> Void) {
        _filter = State(initialValue: filter)
        self.categories = categories
        self.onApply = onApply
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("카테고리")
                    chipRow(categories, isSelected: { filter.category == $0 }, onTap: { filter.category = $0 })
                    sectionTitle("가격대")
                    chipRow(priceTitles, isSelected: { filter.priceRange?.rawValue == $0 }, onTap: togglePriceRange)
                    sectionTitle("정렬 기준")
                    sortList
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomAction }
    }

    private var topBar: some View {
        ZStack {
            Text("상품 필터")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)
            HStack {
                Button { dismiss() } label: {
                    Image("ProductListBack")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("필터 닫기")
                Spacer()
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
        .background(EUMColor.backgroundSubtleSwiftUI)
    }

    private var priceTitles: [String] { ProductListFilter.PriceRange.allCases.map(\.rawValue) }

    private func togglePriceRange(_ title: String) {
        let range = ProductListFilter.PriceRange(rawValue: title)
        filter.priceRange = filter.priceRange == range ? nil : range
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(EUMTypography.labelMedium)
            .foregroundStyle(EUMColor.text1SwiftUI)
            .eumNormalLineHeight(fontName: EUMFontName.medium, size: 14)
    }

    private func chipRow(_ titles: [String], isSelected: @escaping (String) -> Bool, onTap: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(titles, id: \.self) { title in
                    let selected = isSelected(title)
                    Button { onTap(title) } label: {
                        Text(title)
                            .font(.custom(EUMFontName.medium, size: 13, relativeTo: .subheadline))
                            .foregroundStyle(selected ? EUMColor.inverseSwiftUI : EUMColor.text1SwiftUI)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(selected ? EUMColor.text1SwiftUI : EUMColor.backgroundSwiftUI, in: Capsule())
                            .overlay {
                                if !selected { Capsule().strokeBorder(EUMColor.lineSwiftUI, lineWidth: 1) }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("product-filter-chip-\(title)")
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private var sortList: some View {
        VStack(spacing: 0) {
            ForEach(Array(ProductListViewModel.SortOption.allCases.enumerated()), id: \.element) { index, option in
                if index > 0 {
                    Rectangle().fill(EUMColor.dividerSoftSwiftUI).frame(height: 1)
                }
                Button { filter.sort = option } label: {
                    HStack {
                        Text(option.rawValue)
                            .font(EUMTypography.bodySmall)
                            .foregroundStyle(EUMColor.text1SwiftUI)
                        Spacer(minLength: 8)
                        EUMRadioIndicator(isSelected: filter.sort == option)
                    }
                    .frame(height: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.rawValue)
                .accessibilityAddTraits(filter.sort == option ? .isSelected : [])
            }
        }
        .padding(.horizontal, 16)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
    }

    private var bottomAction: some View {
        EUMButton(title: "필터 적용", size: .large) {
            onApply(filter)
            dismiss()
        }
        .accessibilityIdentifier("product-filter-apply")
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(EUMColor.backgroundSwiftUI.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1) }
    }
}

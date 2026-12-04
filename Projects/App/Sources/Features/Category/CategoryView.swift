import SwiftUI

struct CategoryView: View {
    enum ContentMode {
        case products
        case brands
    }

    var onSearchTap: () -> Void
    var onAllProductsTap: () -> Void
    var onCategoryTap: (HomeCategory) -> Void
    var onProductTap: (HomeProduct) -> Void
    var onFavoriteTap: (String) -> Void
    var onSelectTab: (EUMTabBar.Tab) -> Void
    var cartCount: Int

    @State private var contentMode: ContentMode = DebugLaunchState.matches("A-33", "A-34") ? .brands : .products
    @State private var selectedBrandID: String? = DebugLaunchState.matches("A-34") ? "brand-a" : nil
    @State private var serverCategories: [HomeCategory]?
    @State private var categoryLoadFailed = false

    private let repository = CatalogRepository()

    /// Local Figma samples, used by UI tests and Figma capture runs (`CatalogRepository.usesLocalSamples`).
    private let sampleCategories: [HomeCategory] = [
        HomeCategory(id: "ppe", title: "개인보호장비", iconName: "CategoryHardHat"),
        HomeCategory(id: "uniform", title: "작업복/유니폼", iconName: "CategoryClothing"),
        HomeCategory(id: "road", title: "교통·도로 안전", iconName: "CategoryRoad"),
        HomeCategory(id: "fire", title: "소방·방재용품", iconName: "CategoryFire"),
        HomeCategory(id: "industry", title: "산업 현장용품", iconName: "CategoryIndustry"),
        HomeCategory(id: "security", title: "보안·감시", iconName: "CategorySecurity"),
        HomeCategory(id: "life", title: "생활 안전용품", iconName: "CategoryLife"),
        HomeCategory(id: "custom", title: "맞춤 제작/납품", iconName: "CategoryCustom")
    ]

    var body: some View {
        if let selectedBrandID {
            BrandDetailView(
                brandID: selectedBrandID,
                cartCount: cartCount,
                onBack: { self.selectedBrandID = nil },
                onBrandSelected: { self.selectedBrandID = $0 },
                onShowAllBrands: {
                    self.selectedBrandID = nil
                    contentMode = .brands
                },
                onSelectTab: { tab in
                    self.selectedBrandID = nil
                    onSelectTab(tab)
                },
                onFavoriteTap: onFavoriteTap,
                onProductTap: onProductTap
            )
        } else {
            categoryDirectory
                .task {
                    if serverCategories == nil { await loadCategories() }
                }
        }
    }

    private var displayedCategories: [HomeCategory] {
        CatalogRepository.usesLocalSamples ? sampleCategories : (serverCategories ?? [])
    }

    @ViewBuilder
    private var categoryLoadState: some View {
        if categoryLoadFailed {
            VStack(spacing: 12) {
                Text("카테고리를 불러오지 못했어요.")
                    .font(EUMTypography.bodySmall)
                    .foregroundStyle(EUMColor.text3SwiftUI)
                EUMButton(title: "다시 시도", kind: .secondary, size: .small) {
                    Task { await loadCategories() }
                }
                .fixedSize()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        } else {
            VStack(spacing: 12) {
                ForEach(0..<6, id: \.self) { _ in
                    EUMSkeletonBlock(height: 44, cornerRadius: 8)
                }
            }
            .padding(.vertical, 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("카테고리를 불러오는 중")
        }
    }

    private func loadCategories() async {
        guard !CatalogRepository.usesLocalSamples else { return }
        categoryLoadFailed = false
        do {
            serverCategories = try await repository.categories()
        } catch {
            categoryLoadFailed = true
        }
    }

    private var categoryDirectory: some View {
        VStack(spacing: 0) {
            topBar

            ScrollViewReader { proxy in
                ScrollView {
                    // Figma A-03 keeps 8 pt around the segment strip; A-33 places it flush with the spotlight.
                    VStack(spacing: contentMode == .products ? 8 : 0) {
                        contentModeSelector

                        if contentMode == .products {
                            productCategories
                        } else {
                            BrandDirectoryView(
                                onIndexSelected: { index in proxy.scrollTo(index.isEmpty ? "brand-top" : index, anchor: .top) },
                                onBrandSelected: { selectedBrandID = $0 }
                            )
                            .id("brand-top")
                        }
                    }
                    .padding(.top, contentMode == .products ? 8 : 0)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .refreshable { await loadCategories() }
            }

            EUMTabBar(
                selectedTab: .category,
                cartCount: cartCount,
                accessibilityIDPrefix: "category-tab",
                onSelect: onSelectTab
            )
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
    }

    private var productCategories: some View {
        VStack(spacing: 0) {
            Button(action: onAllProductsTap) {
                HStack {
                    Text("전체 제품 보기")
                        .font(EUMTypography.labelLarge)
                        .tracking(-0.16)
                        .foregroundStyle(EUMColor.text1SwiftUI)

                    Spacer()

                    Image("SectionChevron")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                }
                .padding(.horizontal, EUMSpacing.homeContentInset)
                .frame(height: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Rectangle()
                .fill(EUMColor.lineSwiftUI)
                .frame(height: 1)
                .padding(.horizontal, EUMSpacing.homeContentInset)

            VStack(spacing: 0) {
                if !CatalogRepository.usesLocalSamples && serverCategories == nil {
                    categoryLoadState
                }
                ForEach(displayedCategories) { category in
                    EUMCategoryItem(
                        title: category.title,
                        iconName: category.iconName,
                        layout: .row
                    ) {
                        onCategoryTap(category)
                    }
                    .padding(.horizontal, EUMSpacing.homeContentInset)
                }
            }
            // Figma A-03: 8 pt between the all-products divider and the category rows.
            .padding(.top, 8)
        }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: 44, height: 44)

            Spacer(minLength: 0)

            Text("카테고리")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 0)

            Button(action: onSearchTap) {
                Image("DesignSearch")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("검색")
            .accessibilityIdentifier("category-search")
        }
        .padding(.horizontal, 8)
        .frame(height: 56)
        .background(EUMColor.backgroundSubtleSwiftUI)
    }

    private var contentModeSelector: some View {
        HStack(spacing: 4) {
            modeButton(title: "제품", mode: .products)
            modeButton(title: "브랜드", mode: .brands)
        }
        .padding(4)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(EUMColor.text1SwiftUI, lineWidth: 1))
        .padding(.horizontal, EUMSpacing.homeContentInset)
        .padding(.vertical, 12)
    }

    private func modeButton(title: String, mode: ContentMode) -> some View {
        let isSelected = contentMode == mode

        return Button {
            contentMode = mode
        } label: {
            Text(title)
                .font(EUMTypography.labelMedium)
                .tracking(-0.07)
                .foregroundStyle(isSelected ? EUMColor.inverseSwiftUI : Color(red: 72 / 255, green: 83 / 255, blue: 77 / 255))
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: EUMRadius.medium)
                            .fill(EUMColor.text1SwiftUI)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

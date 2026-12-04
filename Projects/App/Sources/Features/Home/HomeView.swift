import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel
    @StateObject private var addressesViewModel = AddressesViewModel()
    @StateObject private var contactInquiryViewModel = ContactInquiryHistoryViewModel()
    @StateObject private var returnHistoryViewModel = ReturnHistoryViewModel()
    @StateObject private var withdrawalNoticeViewModel = AccountWithdrawalNoticeViewModel()
    @State private var searchText = DebugLaunchState.matches("A-06b") ? "안전모"
        : DebugLaunchState.matches("A-06z") ? SearchResultsViewModel.mockEmptyResultQuery : ""
    @State private var navigation = HomeNavigationState()
    @State private var isShowingDrawer = false
    @State private var isGuestAccount = false
    @State private var presentedMessage: String?
    /// Debug-screen routes open the blocked screen directly, so start from the sample count;
    /// real runs overwrite it from the server before any withdrawal route opens.
    @State private var activeWithdrawalOrderCount = OrderHistoryItem.samples.filter { $0.status != .delivered }.count
    @State private var companyIntroductionReturnsToDrawer = false
    @State private var hasAppliedDebugScreen = false

    init(viewModel: HomeViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .content(content):
                contentView(content)
            case .failed:
                HomeLoadErrorView(onRetry: { Task { await viewModel.retry() } })
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .overlay {
            AppDrawerView(
                isPresented: $isShowingDrawer,
                onDismiss: { withAnimation(.easeOut(duration: 0.2)) { isShowingDrawer = false } },
                onMyInfo: {
                    isShowingDrawer = false
                    isGuestAccount = false
                    selectTab(.account)
                },
                onDestination: { destination in
                    isShowingDrawer = false
                    if destination == "맞춤 제작·견적 문의" {
                        openRoute(.quoteInquiry(nil))
                    } else if destination == "회사소개" {
                        companyIntroductionReturnsToDrawer = true
                        openRoute(.companyIntroduction)
                    } else if destination == "고객지원" {
                        openRoute(.customerCenter)
                    } else if destination == "공지사항" {
                        openRoute(.announcements)
                    } else if destination == "이벤트" {
                        openRoute(.events)
                    } else {
                        presentedMessage = "\(destination) 화면은 아직 연결되지 않았어요."
                    }
                },
                onSettings: {
                    isShowingDrawer = false
                    openRoute(.settings)
                },
                onLogout: { isShowingDrawer = false; logout() }
            )
            .zIndex(isShowingDrawer ? 1 : 0)
        }
        .alert("안내", isPresented: Binding(
            get: { presentedMessage != nil },
            set: { if !$0 { presentedMessage = nil } }
        )) {
            Button("확인", role: .cancel) { presentedMessage = nil }
        } message: {
            Text(presentedMessage ?? "")
        }
        .task {
            if case .loading = viewModel.state {
                await viewModel.load()
            }
            applyDebugScreenIfNeeded()
            isGuestAccount = await AccountStore.shared.launchGuestState(localDefault: isGuestAccount)
        }
    }

    private func applyDebugScreenIfNeeded() {
        #if DEBUG
        guard !hasAppliedDebugScreen, let code = DebugScreenLaunch.requestedCode(), case let .content(content) = viewModel.state,
              let actions = DebugScreenLaunch.actions(for: code, content: content) else { return }
        hasAppliedDebugScreen = true
        DebugScreenLaunch.perform(actions, tab: { isGuestAccount = $1; selectTab($0) }, route: openRoute,
                                  destination: { navigation.push($0) }, drawer: { isShowingDrawer = true })
        #endif
    }

    @ViewBuilder
    private func tabContent(_ content: HomeContent) -> some View {
        switch navigation.selectedTab {
        case .cart:
            CartView(
                cartCount: content.cartCount,
                onSelectTab: selectTab,
                onCheckout: { navigation.push(.checkoutAddress) },
                onProductTap: { openProductDetail($0.homeProduct) },
                onQuoteRequest: { openRoute(.quoteInquiry($0.homeProduct)) }
            )
        case .search:
            SearchView(
                searchText: $searchText,
                cartCount: content.cartCount,
                products: content.recommendedProducts + content.bestSellerProducts,
                onFavoriteTap: { viewModel.toggleFavorite(productID: $0) },
                onProductTap: openProductDetail,
                onQuoteTap: { openRoute(.quoteInquiry(nil)) },
                onBack: { navigation.backFromSearch() },
                onSelectTab: selectTab
            )
        case .account:
            accountView(cartCount: content.cartCount)
        case .category:
            categoryView(content)
        case .home:
            homeView(content)
        }
    }

    @ViewBuilder
    private func accountView(cartCount: Int) -> some View {
        HomeAccountTabView(
            cartCount: cartCount,
            isGuestAccount: isGuestAccount,
            onSelectTab: selectTab,
            onRoute: openRoute,
            onProductTap: openProductDetail
        )
    }

    @ViewBuilder
    private func categoryView(_ content: HomeContent) -> some View {
        CategoryView(
            onSearchTap: { navigation.push(.contextualSearch) },
            onAllProductsTap: {
                openProductList(title: "전체 제품", products: content.recommendedProducts + content.bestSellerProducts)
            },
            onCategoryTap: { category in
                if category.id == "custom" {
                    openRoute(.quoteInquiry(nil))
                } else if CatalogRepository.usesLocalSamples {
                    openProductList(title: category.title, products: content.recommendedProducts + content.bestSellerProducts)
                } else {
                    Task {
                        let products = (try? await CatalogRepository().products(categoryID: category.id)) ?? []
                        openProductList(title: category.title, products: products)
                    }
                }
            },
            onProductTap: openProductDetail,
            onFavoriteTap: { viewModel.toggleFavorite(productID: $0) },
            onSelectTab: selectTab,
            cartCount: content.cartCount
        )
    }

    private func homeView(_ content: HomeContent) -> some View {
        VStack(spacing: 0) {
            EUMTopBar(
                title: "안전맛집",
                onMenuTap: { withAnimation(.easeOut(duration: 0.2)) { isShowingDrawer = true } },
                onNotificationTap: { openRoute(.accountCollection(.notifications)) }
            )
            HomeLandingContentView(
                content: content,
                searchText: $searchText,
                onFavoriteTap: { viewModel.toggleFavorite(productID: $0) },
                onQuoteTap: { openRoute(.quoteInquiry(nil)) },
                onSearchSubmit: { navigation.push(.contextualSearch) },
                onRefresh: { await viewModel.retry() },
                onHeroTap: {
                    openProductList(title: "전체 제품", products: content.recommendedProducts + content.bestSellerProducts)
                },
                onCompanyIntroductionTap: {
                    companyIntroductionReturnsToDrawer = false
                    openRoute(.companyIntroduction)
                },
                onRecommendedTap: {
                    openProductList(title: "추천 제품", products: content.recommendedProducts)
                },
                onBestSellersTap: {
                    openProductList(title: "베스트 셀러", products: content.bestSellerProducts)
                },
                onProductTap: openProductDetail
            )
            EUMTabBar(
                selectedTab: navigation.selectedTab,
                cartCount: content.cartCount,
                accessibilityIDPrefix: "home-tab",
                onSelect: selectTab
            )
        }
    }

    private func selectTab(_ tab: EUMTabBar.Tab) {
        companyIntroductionReturnsToDrawer = false
        navigation.selectTab(tab)
    }

    private func returnHome() {
        companyIntroductionReturnsToDrawer = false
        navigation.returnHome()
    }

    private func openRoute(_ route: HomeModalRoute) {
        navigation.push(.screen(route))
    }

    private func goBack() {
        navigation.back()
        if navigation.isEmpty && companyIntroductionReturnsToDrawer {
            isShowingDrawer = true
            companyIntroductionReturnsToDrawer = false
        }
    }

    private func logout() {
        companyIntroductionReturnsToDrawer = false
        Task { await AccountStore.shared.logout() }
        isGuestAccount = true
        navigation.selectTab(.account)
    }

    private func openProductList(title: String, products: [HomeProduct]) {
        navigation.push(.productList(HomeProductListSelection(title: title, products: products)))
    }

    private func openProductDetail(_ product: HomeProduct) {
        navigation.push(.product(product))
    }

    /// Asks `GET /api/v1/me/withdrawal-check` which withdrawal screen to open.
    /// UI-test and debug-screen runs keep the sample orders so Figma captures stay stable.
    private func showWithdrawalEntry() {
        guard !CatalogRepository.usesLocalSamples else {
            activeWithdrawalOrderCount = OrderHistoryItem.samples.filter { $0.status != .delivered }.count
            openRoute(activeWithdrawalOrderCount > 0 ? .accountWithdrawalBlocked : .accountWithdrawalNotice)
            return
        }
        Task {
            do {
                let check = try await AppServices.shared.myWithdrawalCheck()
                activeWithdrawalOrderCount = check.activeOrderCount
                openRoute(check.withdrawable ? .accountWithdrawalNotice : .accountWithdrawalBlocked)
            } catch {
                presentedMessage = (error as? LocalizedError)?.errorDescription
                    ?? "탈퇴 가능 여부를 확인하지 못했습니다. 잠시 후 다시 시도해 주세요."
            }
        }
    }
}

private extension HomeView {
    func contentView(_ content: HomeContent) -> some View {
        ZStack {
            tabContent(content)
                .navigationLayer(isActive: navigation.isEmpty)
            ForEach(navigation.entries) { entry in
                destinationView(entry.destination, content: content)
                    .navigationLayer(isActive: entry.id == navigation.topID)
            }
        }
    }

    @ViewBuilder
    func destinationView(_ destination: HomeDestination, content: HomeContent) -> some View {
        switch destination {
        case let .screen(route):
            modalRouteHost(route, content: content)
        case let .product(product):
            ProductDetailView(
                product: product,
                onBack: goBack,
                onQuoteTap: { openRoute(.quoteInquiry(product)) },
                onOpenCart: { selectTab(.cart) },
                onPurchase: { navigation.push(.checkoutAddress) },
                onRelatedProductTap: openProductDetail,
                onProductInquiry: { openRoute(.inquiryCompose(.product(name: product.title))) },
                onShowAllReviews: { openRoute(.productReviews(product)) },
                onShippingDetails: { openRoute(.shippingPolicy(product)) }
            )
        case let .productList(selection):
            productListDestination(selection, content: content)
        case .contextualSearch:
            contextualSearchDestination(content: content)
        case .checkoutAddress:
            CheckoutAddressView(
                onBack: goBack,
                onNext: { navigation.push(.checkoutPayment) },
                onAddressChange: { openRoute(.accountCollection(.addresses)) }
            )
        case .checkoutPayment:
            CheckoutPaymentView(
                onBack: goBack,
                onPaymentComplete: { navigation.push(.checkoutComplete($0)) }
            )
        case let .checkoutComplete(paymentMethod):
            CheckoutCompleteView(
                paymentMethod: paymentMethod,
                onClose: returnHome,
                onContinueShopping: returnHome,
                onOrderDetails: {
                    let session = CheckoutSession.shared
                    if session.isLive, let completed = session.completedOrder, !completed.orderNumber.isEmpty {
                        // Order detail reloads everything from `GET /orders/{orderNo}`.
                        openRoute(.orderDetail(OrderHistoryItem(
                            id: completed.orderNumber,
                            status: paymentMethod == .virtualAccount ? .awaitingPayment : .paymentComplete,
                            orderDate: "",
                            orderNumber: completed.orderNumber,
                            productName: session.orderSummaryTitle,
                            priceAndQuantity: completed.paymentAmount
                        )))
                    } else {
                        let index = paymentMethod == .virtualAccount ? 0 : 1
                        openRoute(.orderDetail(OrderHistoryItem.samples[index]))
                    }
                }
            )
        }
    }

    @ViewBuilder
    private func productListDestination(_ selection: HomeProductListSelection, content: HomeContent) -> some View {
        ProductListView(
            title: selection.title,
            products: selection.products,
            selectedTab: navigation.selectedTab,
            cartCount: content.cartCount,
            onBack: goBack,
            onFavoriteTap: { viewModel.toggleFavorite(productID: $0) },
            onSelectTab: { tab in
                if tab == .search {
                    navigation.push(.contextualSearch)
                } else {
                    selectTab(tab)
                }
            },
            onProductTap: openProductDetail,
            onSearchTap: { navigation.push(.contextualSearch) }
        )
    }

    @ViewBuilder
    private func contextualSearchDestination(content: HomeContent) -> some View {
        SearchView(
            searchText: $searchText,
            cartCount: content.cartCount,
            products: content.recommendedProducts + content.bestSellerProducts,
            onFavoriteTap: { viewModel.toggleFavorite(productID: $0) },
            onProductTap: openProductDetail,
            onQuoteTap: { openRoute(.quoteInquiry(nil)) },
            onBack: goBack,
            onSelectTab: { tab in
                if tab != .search { selectTab(tab) }
            }
        )
    }

    func modalRouteHost(_ route: HomeModalRoute, content: HomeContent) -> some View {
        HomeModalRouteHostView(
            route: route,
            addressViewModel: addressesViewModel,
            contactInquiryViewModel: contactInquiryViewModel,
            withdrawalNoticeViewModel: withdrawalNoticeViewModel,
            returnHistoryViewModel: returnHistoryViewModel,
            isGuestAccount: isGuestAccount,
            activeWithdrawalOrderCount: activeWithdrawalOrderCount,
            onBack: goBack,
            onSearch: { navigation.push(.contextualSearch) },
            onRoute: openRoute,
            onMessage: { presentedMessage = $0 },
            onProductTap: openProductDetail,
            onBrowseProducts: {
                openProductList(title: "전체 제품", products: content.recommendedProducts + content.bestSellerProducts)
            },
            onAddressChange: { _ in openRoute(.accountCollection(.addresses)) },
            onViewContactInquiries: viewContactInquiries,
            onSubmitReturnRequest: { item in
                let submittedItem = returnHistoryViewModel.addSubmission(item)
                openRoute(.returnRequestComplete(submittedItem))
            },
            onConfirmReturnWithdrawal: { item in
                guard let updatedItem = returnHistoryViewModel.markWithdrawn(id: item.id) else {
                    presentedMessage = "철회할 수 있는 신청 상태가 아닙니다."
                    return
                }
                openRoute(.returnWithdrawalComplete(updatedItem))
            },
            onViewReturnHistory: {
                navigation.resetAndPush(.screen(.returnHistory))
            },
            onHome: returnHome,
            onWithdrawal: showWithdrawalEntry,
            onLogout: logout,
            onLoginSuccess: { isGuestAccount = false; goBack(); Task { await AccountStore.shared.reload() } }
        )
    }

    private func viewContactInquiries() {
        navigation.back()
        navigation.back()
        if case .screen(.accountCollection(.contactHistory))? = navigation.entries.last?.destination {
            return
        }
        openRoute(.accountCollection(.contactHistory))
    }
}

private extension View {
    func navigationLayer(isActive: Bool) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(isActive ? 1 : 0)
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
    }
}

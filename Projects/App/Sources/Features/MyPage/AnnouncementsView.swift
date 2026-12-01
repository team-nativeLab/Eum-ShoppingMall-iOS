import SwiftUI

@MainActor
struct AnnouncementsView: View {
    let viewModel: AnnouncementsViewModel
    let onBack: () -> Void
    let onOpenAnnouncement: (AnnouncementItem) -> Void
    @State private var announcements: [AnnouncementItem]
    @State private var isLoading = false
    @State private var errorMessage: String?

    init(
        viewModel: AnnouncementsViewModel? = nil,
        onBack: @escaping () -> Void,
        onOpenAnnouncement: @escaping (AnnouncementItem) -> Void
    ) {
        let resolvedViewModel = viewModel ?? AnnouncementsViewModel()
        self.viewModel = resolvedViewModel
        _announcements = State(initialValue: resolvedViewModel.announcements)
        self.onBack = onBack
        self.onOpenAnnouncement = onOpenAnnouncement
    }

    var body: some View {
        Group {
            if announcements.isEmpty {
                if isLoading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 12) {
                        AnnouncementsEmptyView(onBack: onBack)
                        if let errorMessage {
                            Text(errorMessage)
                                .font(EUMTypography.bodySmall)
                                .foregroundStyle(EUMColor.text3SwiftUI)
                        }
                    }
                }
            } else {
                VStack(spacing: 0) {
                    topBar
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(announcements) { announcement in
                                announcementRow(announcement)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .refreshable { await loadAnnouncements() }
                }
                .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
            }
        }
        .task { await loadAnnouncements() }
    }

    @MainActor
    private func loadAnnouncements() async {
        guard !CatalogRepository.usesLocalSamples, let api = AppServices.shared.api?.support else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await api.notices(page: 0, size: 30)
            announcements = page.content.compactMap(AnnouncementItem.map)
            errorMessage = nil
        } catch {
            errorMessage = "공지사항을 불러오지 못했습니다. 네트워크 연결 후 다시 시도해 주세요."
        }
    }

    private var topBar: some View {
        ZStack {
            Text("공지사항")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)
            HStack {
                Button(action: onBack) {
                    Image("ProductDetailBack")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("이전 화면으로 돌아가기")
                Spacer()
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
    }

    @ViewBuilder
    private func announcementRow(_ announcement: AnnouncementItem) -> some View {
        let content = VStack(alignment: .leading, spacing: 8) {
            if announcement.isPinned {
                Text("공지")
                    .font(EUMTypography.captionMedium)
                    .foregroundStyle(EUMColor.inverseSwiftUI)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .background(EUMColor.text1SwiftUI, in: RoundedRectangle(cornerRadius: 4))
            }
            Text(announcement.title)
                .font(EUMTypography.bodyMedium)
                .tracking(-0.075)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(announcement.date)
                .font(EUMTypography.captionRegular)
                .foregroundStyle(EUMColor.text3SwiftUI)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(announcement.isPinned ? EUMColor.backgroundSubtleSwiftUI : EUMColor.backgroundSwiftUI)
        .overlay(alignment: .bottom) { Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1) }

        if announcement.opensDetail {
            Button { onOpenAnnouncement(announcement) } label: { content }
                .buttonStyle(.plain)
                .accessibilityHint("공지사항 상세 내용을 봅니다")
        } else {
            content
        }
    }
}

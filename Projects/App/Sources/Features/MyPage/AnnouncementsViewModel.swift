import Foundation

struct AnnouncementItem: Identifiable, Equatable {
    let id: String
    let title: String
    let date: String
    let isPinned: Bool
    let opensDetail: Bool
    let viewCount = "000"
    var remoteBody: String?
    var isRemote = false
    var bodyText: String {
        remoteBody ?? (isRemote ? "" : "공지 내용이 들어갑니다. 공지 본문은 관리자가 작성한 내용으로 서버에서 받아 보여 줍니다.\n\n공지 내용이 들어갑니다.")
    }
    let attachmentName = "파일명.pdf"
    let attachmentSize = "0.0MB"

    static func map(_ response: APINotice) -> AnnouncementItem? {
        guard let id = response.id, let title = response.title, !title.isEmpty else { return nil }
        return AnnouncementItem(
            id: String(id),
            title: title,
            date: response.createdAt.map(shortDate) ?? "",
            isPinned: response.pinned,
            opensDetail: true,
            remoteBody: response.content,
            isRemote: true
        )
    }

    func replacingRemoteBody(_ body: String?) -> AnnouncementItem {
        AnnouncementItem(
            id: id,
            title: title,
            date: date,
            isPinned: isPinned,
            opensDetail: opensDetail,
            remoteBody: body,
            isRemote: isRemote
        )
    }

    private static func shortDate(_ value: String) -> String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: value) else { return String(value.prefix(10)) }
        let output = DateFormatter()
        output.locale = Locale(identifier: "en_US_POSIX")
        output.dateFormat = "yyyy.MM.dd"
        return output.string(from: date)
    }
}

@MainActor
struct AnnouncementsViewModel {
    let announcements: [AnnouncementItem]

    init(announcements: [AnnouncementItem]? = nil, useLocalSamples: Bool? = nil) {
        let useSamples = useLocalSamples ?? CatalogRepository.usesLocalSamples
        self.announcements = announcements ?? (useSamples && !DebugLaunchState.matches("A-40z") ? Self.mockAnnouncements : [])
    }

    var isEmpty: Bool {
        announcements.isEmpty
    }

    static let mockAnnouncements = [
        AnnouncementItem(id: "notice-1", title: "[공지] 개인정보 처리방침 개정 안내", date: "0000.00.00", isPinned: true, opensDetail: true),
        AnnouncementItem(id: "notice-2", title: "[공지] 설 연휴 배송 일정 안내", date: "0000.00.00", isPinned: true, opensDetail: false),
        AnnouncementItem(id: "notice-3", title: "공지사항 제목이 들어갑니다", date: "0000.00.00", isPinned: false, opensDetail: false),
        AnnouncementItem(
            id: "notice-4",
            title: "공지사항 제목이 들어갑니다. 제목이 길면 두 줄까지 보여 주고 나머지는 말줄임합니다",
            date: "0000.00.00",
            isPinned: false,
            opensDetail: false
        ),
        AnnouncementItem(id: "notice-5", title: "공지사항 제목이 들어갑니다", date: "0000.00.00", isPinned: false, opensDetail: false),
        AnnouncementItem(id: "notice-6", title: "공지사항 제목이 들어갑니다", date: "0000.00.00", isPinned: false, opensDetail: false),
        AnnouncementItem(id: "notice-7", title: "공지사항 제목이 들어갑니다", date: "0000.00.00", isPinned: false, opensDetail: false)
    ]
}

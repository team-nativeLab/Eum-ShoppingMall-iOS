import Combine
import Foundation
import SwiftUI

enum QuoteInquiryStatus: String, CaseIterable, Identifiable {
    case all = "전체"
    case received = "접수"
    case consulting = "상담중"
    case quoteSent = "견적 발송"
    case completed = "완료"
    case canceled = "취소"

    var id: String { rawValue }
}

/// Figma A-25 HF/Badge: warning tint (접수·견적 발송), success tint (완료), outlined (상담중), plain (취소).
extension QuoteInquiryStatus {
    var badgeForeground: Color {
        switch self {
        case .received, .quoteSent: EUMColor.warningSwiftUI
        case .completed: EUMColor.successSwiftUI
        case .canceled: EUMColor.text3SwiftUI
        default: EUMColor.text2SwiftUI
        }
    }

    var badgeBackground: Color {
        switch self {
        case .received, .quoteSent: EUMColor.warningTintSwiftUI
        case .completed: EUMColor.successTintSwiftUI
        default: .clear
        }
    }

    var badgeBorder: Color {
        self == .consulting ? EUMColor.lineStrongSwiftUI : .clear
    }
}

struct QuoteInquiryRecord: Identifiable, Equatable {
    let id: String
    let date: String
    let inquiryNumber: String
    let status: QuoteInquiryStatus
    let title: String
    let productSummary: String
    let showsDocument: Bool
    /// What the member submitted (`GET /api/v1/quotes`); nil for Figma sample records.
    var submitted: QuoteSubmittedDetails? = nil
}

struct QuoteSubmittedDetails: Equatable {
    let companyName: String
    let managerName: String
    let phone: String
    let email: String
    let content: String
}

@MainActor
final class QuoteHistoryViewModel: ObservableObject {
    @Published var selectedStatus: QuoteInquiryStatus = .all

    @Published private(set) var inquiries: [QuoteInquiryRecord]
    @Published private(set) var errorMessage: String?

    static let samples = [
        record("quote-1", status: .quoteSent, showsDocument: true),
        record("quote-2", status: .consulting),
        record("quote-3", status: .received),
        record("quote-4", status: .completed),
        record("quote-5", status: .canceled)
    ]

    init(inquiries: [QuoteInquiryRecord]? = nil) {
        self.inquiries = inquiries ?? (AccountSampleData.showsSamples ? Self.samples : [])
    }

    /// Loads `GET /api/v1/quotes` in live runs; injected and sample records stay as they are.
    func load() async {
        guard !CatalogRepository.usesLocalSamples else { return }
        do {
            inquiries = try await AppServices.shared.myQuotes().compactMap(Self.record(from:))
            errorMessage = nil
        } catch {
            errorMessage = "견적 문의 내역을 불러오지 못했습니다."
        }
    }

    static func record(from quote: APIQuote) -> QuoteInquiryRecord? {
        guard let id = quote.id else { return nil }
        let content = quote.content ?? ""
        let firstLine = content.split(separator: "\n").first.map(String.init) ?? ""
        let productLine = content.components(separatedBy: "\n").first { $0.hasPrefix("- ") }
        return QuoteInquiryRecord(
            id: String(id),
            date: displayDate(quote.createdAt),
            inquiryNumber: "Q-\(id)",
            status: status(from: quote.status),
            title: firstLine.isEmpty ? "견적 문의" : firstLine.replacingOccurrences(of: "[문의 유형] ", with: "") + " 문의",
            productSummary: productLine.map { String($0.dropFirst(2)) } ?? (quote.companyName ?? ""),
            showsDocument: false,
            submitted: QuoteSubmittedDetails(
                companyName: quote.companyName ?? "",
                managerName: quote.managerName ?? "",
                phone: quote.phone ?? "",
                email: quote.email ?? "",
                content: content
            )
        )
    }

    /// Server statuses: RECEIVED(접수), IN_PROGRESS(처리 중), COMPLETED(완료).
    static func status(from raw: String?) -> QuoteInquiryStatus {
        switch raw?.uppercased() {
        case "IN_PROGRESS": .consulting
        case "COMPLETED": .completed
        default: .received
        }
    }

    private static func displayDate(_ raw: String?) -> String {
        guard let raw, raw.count >= 10 else { return "" }
        return raw.prefix(10).replacingOccurrences(of: "-", with: ".")
    }

    var visibleInquiries: [QuoteInquiryRecord] {
        guard selectedStatus != .all else { return inquiries }
        return inquiries.filter { $0.status == selectedStatus }
    }

    private static func record(
        _ id: String,
        status: QuoteInquiryStatus,
        showsDocument: Bool = false
    ) -> QuoteInquiryRecord {
        QuoteInquiryRecord(
            id: id,
            date: "0000.00.00",
            inquiryNumber: "0000000000",
            status: status,
            title: "견적 문의 제목",
            productSummary: "제품명 외 0건 · 총 0개",
            showsDocument: showsDocument
        )
    }
}

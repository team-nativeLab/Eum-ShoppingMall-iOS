import Combine
import Foundation

struct QuoteDetailProduct: Identifiable, Equatable {
    let id: String
    let name: String
    let quantity: Int
}

@MainActor
final class QuoteDetailViewModel: ObservableObject {
    let inquiry: QuoteInquiryRecord
    let response = "담당자 답변 내용"
    let amount = "₩00,000"
    let validity = "0000.00.00까지"
    let manager = "홍길동 · 0000-0000"
    let quoteFileName = "견적서.pdf"

    /// Server records show what the member submitted; Figma samples keep the placeholders.
    var company: String { inquiry.submitted?.companyName ?? "회사명" }
    var requesterName: String { inquiry.submitted?.managerName ?? "홍길동" }
    var contact: String { inquiry.submitted?.phone ?? "010-0000-0000" }
    var email: String { inquiry.submitted.map { $0.email.isEmpty ? "-" : $0.email } ?? "example@email.com" }
    var desiredDate: String { submittedField("[납품 희망일] ") ?? (inquiry.submitted == nil ? "0000.00.00" : "-") }
    var deliveryAddress: String { submittedField("[납품 지역] ") ?? (inquiry.submitted == nil ? "(00000) 주소" : "-") }
    var requestDetails: String { inquiry.submitted?.content ?? "요청 내용" }
    var requestFileName: String { submittedField("[첨부 파일] ") ?? (inquiry.submitted == nil ? "첨부파일.pdf" : "첨부 없음") }

    var products: [QuoteDetailProduct] {
        guard let content = inquiry.submitted?.content else {
            return [
                QuoteDetailProduct(id: "product-1", name: "제품명", quantity: 0),
                QuoteDetailProduct(id: "product-2", name: "제품명", quantity: 0)
            ]
        }
        // "- 제품명 / 옵션 L / 300개" lines written by QuoteInquiryViewModel.requestContent.
        return content.components(separatedBy: "\n").filter { $0.hasPrefix("- ") }.enumerated().map { index, line in
            let parts = line.dropFirst(2).components(separatedBy: " / ")
            let quantity = parts.last.flatMap { Int($0.replacingOccurrences(of: "개", with: "")) } ?? 0
            return QuoteDetailProduct(id: "product-\(index)", name: parts.first ?? String(line.dropFirst(2)), quantity: quantity)
        }
    }

    private func submittedField(_ prefix: String) -> String? {
        inquiry.submitted?.content.components(separatedBy: "\n").first { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) }
    }

    let stepTitles = ["접수", "상담중", "견적 발송", "완료"]

    init(inquiry: QuoteInquiryRecord) {
        self.inquiry = inquiry
    }

    var currentStepIndex: Int {
        switch inquiry.status {
        case .received: 0
        case .consulting: 1
        case .quoteSent: 2
        case .completed, .canceled: 3
        case .all: 0
        }
    }
}

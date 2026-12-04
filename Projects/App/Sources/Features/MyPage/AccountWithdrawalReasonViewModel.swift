import Combine
import Foundation

struct WithdrawalReasonOption: Identifiable, Equatable {
    let id: String
    let title: String
}

@MainActor
final class AccountWithdrawalReasonViewModel: ObservableObject {
    typealias Withdraw = (_ password: String?, _ reason: String, _ reasonDetail: String?) async throws -> Void

    enum SubmitResult: Equatable {
        case completed
        case invalidPassword
        case failed(String)
    }

    /// Sample runs (UI tests, debug screens) keep the local mock password; real runs ask the server.
    private let usesSamples: Bool
    private let withdraw: Withdraw
    private let mockValidPassword = "password"

    @Published var selectedReasonID: String
    @Published var reasonDetail: String
    @Published var password: String
    @Published var isPasswordVisible = false
    @Published private(set) var isPasswordInvalid = false
    @Published private(set) var isSubmitting = false

    let reasonOptions = [
        WithdrawalReasonOption(id: "rarely-used", title: "자주 이용하지 않아요"),
        WithdrawalReasonOption(id: "few-products", title: "원하는 상품이 없어요"),
        WithdrawalReasonOption(id: "price", title: "가격이 비싸요"),
        WithdrawalReasonOption(id: "delivery", title: "배송이 불만족스러워요"),
        WithdrawalReasonOption(id: "privacy", title: "개인정보가 걱정돼요"),
        WithdrawalReasonOption(id: "other", title: "기타")
    ]

    let reasonDetailLimit = 200

    init(
        usesSamples: Bool? = nil,
        withdraw: @escaping Withdraw = { password, reason, reasonDetail in
            try await AppServices.shared.withdrawMe(password: password, reason: reason, reasonDetail: reasonDetail)
        }
    ) {
        let usesSamples = usesSamples ?? AccountSampleData.showsSamples
        self.usesSamples = usesSamples
        self.withdraw = withdraw
        selectedReasonID = usesSamples ? "other" : ""
        reasonDetail = usesSamples ? "입력한 내용" : ""
        password = usesSamples ? "password" : ""
        if DebugLaunchState.matches("A-26r-pw") {
            password = "password1"
            isPasswordInvalid = true
        }
    }

    var isOtherSelected: Bool { selectedReasonID == "other" }
    var reasonDetailCount: Int { reasonDetail.count }
    var canSubmit: Bool {
        !isSubmitting && !selectedReasonID.isEmpty && !password.isEmpty && (!isOtherSelected || !reasonDetail.isEmpty)
    }

    func updatePassword(_ value: String) {
        password = value
        isPasswordInvalid = false
    }

    /// Checks the password before the confirmation dialog. Real runs leave the check to the server.
    @discardableResult
    func validatePassword() -> Bool {
        guard usesSamples else { return !password.isEmpty }
        isPasswordInvalid = password != mockValidPassword
        return !isPasswordInvalid
    }

    func updateReasonDetail(_ value: String) {
        reasonDetail = String(value.prefix(reasonDetailLimit))
    }

    /// Sends `DELETE /api/v1/me`. On success the server signs the member out everywhere.
    func submit() async -> SubmitResult {
        guard !usesSamples else { return .completed }
        let reason = reasonOptions.first { $0.id == selectedReasonID }?.title ?? "기타"
        let detail = reasonDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await withdraw(password, reason, detail.isEmpty ? nil : detail)
            return .completed
        } catch {
            if Self.isPasswordError(error) {
                isPasswordInvalid = true
                return .invalidPassword
            }
            return .failed(Self.message(for: error))
        }
    }

    private static func errorCode(_ error: Error) -> String? {
        switch error {
        case let APIClientError.serverRejected(code, _, _): return code
        case let APIClientError.httpFailure(_, payload): return payload?.code
        default: return nil
        }
    }

    private static func isPasswordError(_ error: Error) -> Bool {
        errorCode(error)?.contains("PASSWORD") == true
    }

    private static func message(for error: Error) -> String {
        if errorCode(error) == "ACCOUNT_HAS_ACTIVE_ORDERS" {
            return "진행 중인 주문이 있어 탈퇴할 수 없어요. 주문이 끝난 뒤 다시 시도해 주세요."
        }
        if case let APIClientError.serverRejected(_, message, _) = error { return message }
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message { return message }
        return "탈퇴하지 못했어요. 잠시 후 다시 시도해 주세요."
    }
}

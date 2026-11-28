import Combine
import Foundation

struct WithdrawalReasonOption: Identifiable, Equatable {
    let id: String
    let title: String
}

@MainActor
final class AccountWithdrawalReasonViewModel: ObservableObject {
    init() {
        if DebugLaunchState.matches("A-26r-pw") {
            password = "password1"
            isPasswordInvalid = true
        }
    }

    private let mockValidPassword = "password"

    @Published var selectedReasonID = "other"
    @Published var reasonDetail = "입력한 내용"
    @Published var password = "password"
    @Published var isPasswordVisible = false
    @Published private(set) var isPasswordInvalid = false

    let reasonOptions = (1...5).map { WithdrawalReasonOption(id: "reason-\($0)", title: "탈퇴 사유") } + [
        WithdrawalReasonOption(id: "other", title: "기타")
    ]

    let reasonDetailLimit = 200

    var isOtherSelected: Bool { selectedReasonID == "other" }
    var reasonDetailCount: Int { reasonDetail.count }
    var canSubmit: Bool { !selectedReasonID.isEmpty && !password.isEmpty && (!isOtherSelected || !reasonDetail.isEmpty) }

    func updatePassword(_ value: String) {
        password = value
        isPasswordInvalid = false
    }

    @discardableResult
    func validatePassword() -> Bool {
        isPasswordInvalid = password != mockValidPassword
        return !isPasswordInvalid
    }

    func updateReasonDetail(_ value: String) {
        reasonDetail = String(value.prefix(reasonDetailLimit))
    }
}

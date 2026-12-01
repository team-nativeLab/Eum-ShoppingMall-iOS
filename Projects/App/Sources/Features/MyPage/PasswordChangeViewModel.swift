import Combine
import Foundation

@MainActor
final class PasswordChangeViewModel: ObservableObject {
    @Published var currentPassword = ""
    @Published var newPassword = ""
    @Published var passwordConfirmation = ""
    @Published var isCurrentPasswordVisible = false
    @Published var isNewPasswordVisible = false
    @Published var isConfirmationVisible = false
    @Published private(set) var isSubmitting = false

    private let changePassword: (String, String) async throws -> Void

    init(changePassword: ((String, String) async throws -> Void)? = nil) {
        self.changePassword = changePassword ?? { current, new in
            try await AppServices.shared.changeMyPassword(currentPassword: current, newPassword: new)
        }
    }

    var isCurrentPasswordValid: Bool { !currentPassword.isEmpty }

    var isNewPasswordValid: Bool {
        newPassword.range(of: #"^(?=.*[A-Za-z])(?=.*\d)[\x21-\x7E]{8,64}$"#, options: .regularExpression) != nil
    }

    var passwordsMatch: Bool { newPassword == passwordConfirmation }

    var canChangePassword: Bool {
        isCurrentPasswordValid && isNewPasswordValid && passwordsMatch && !isSubmitting
    }

    func submitMessage() async -> String {
        guard canChangePassword else { return "입력한 내용을 확인해 주세요." }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await changePassword(currentPassword, newPassword)
            return "비밀번호가 변경됐습니다."
        } catch {
            if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message, !message.isEmpty {
                return message
            }
            if error is URLError { return "네트워크 연결을 확인한 뒤 다시 시도해 주세요." }
            return "비밀번호를 변경하지 못했습니다. 현재 비밀번호와 입력 내용을 확인해 주세요."
        }
    }
}

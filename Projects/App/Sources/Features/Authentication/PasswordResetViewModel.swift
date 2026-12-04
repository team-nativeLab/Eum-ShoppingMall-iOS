import Combine
import Foundation

@MainActor
final class PasswordResetViewModel: ObservableObject {
    typealias Confirm = (_ email: String, _ code: String, _ newPassword: String) async throws -> Void

    private let email: String
    private let code: String
    private let usesSamples: Bool
    private let confirm: Confirm

    @Published var password: String
    @Published var passwordConfirmation: String
    @Published var isPasswordVisible = false
    @Published var isConfirmationVisible = false
    @Published private(set) var isSubmitting = false

    init(email: String = "", code: String = "", usesSamples: Bool? = nil, confirm: Confirm? = nil) {
        let usesSamples = usesSamples ?? CatalogRepository.usesLocalSamples
        self.email = email
        self.code = code
        self.usesSamples = usesSamples
        self.confirm = confirm ?? { email, code, newPassword in
            guard let api = AppServices.shared.api else { throw APIClientError.missingBaseURL }
            try await api.authentication.confirmPasswordReset(email: email, code: code, newPassword: newPassword)
        }
        password = usesSamples ? "Abcd1234" : ""
        passwordConfirmation = usesSamples ? "Abcd123" : ""
    }

    var isPasswordValid: Bool {
        (8...64).contains(password.count)
            && !password.contains(where: \.isWhitespace)
            && password.contains(where: \.isLetter)
            && password.contains(where: \.isNumber)
    }

    var passwordsMatch: Bool {
        !passwordConfirmation.isEmpty && passwordConfirmation == password
    }

    var canSubmit: Bool {
        isPasswordValid && passwordsMatch && !isSubmitting
    }

    /// Confirms the email code and sets the new password. Returns an error message, or nil on success.
    func submit() async -> String? {
        guard !usesSamples else { return nil }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await confirm(email, code, password)
            return nil
        } catch {
            return PasswordLookupViewModel.message(
                for: error,
                fallback: "비밀번호를 바꾸지 못했어요. 인증번호를 확인한 뒤 다시 시도해 주세요."
            )
        }
    }
}

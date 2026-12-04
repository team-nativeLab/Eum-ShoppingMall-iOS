import Combine
import Foundation

@MainActor
final class PasswordLookupViewModel: ObservableObject {
    typealias SendCode = (_ email: String) async throws -> Void

    /// Sample runs keep the Figma "verified" state; real runs send a reset code by email.
    let usesSamples: Bool
    private let sendCode: SendCode

    @Published private(set) var email: String
    @Published private(set) var phoneNumber = "010-0000-0000"
    @Published private(set) var verificationCode: String
    @Published private(set) var isPhoneVerified = true
    @Published private(set) var isCodeSent = false
    @Published private(set) var isSending = false
    @Published var message: String?

    init(usesSamples: Bool? = nil, sendCode: SendCode? = nil) {
        let usesSamples = usesSamples ?? CatalogRepository.usesLocalSamples
        self.usesSamples = usesSamples
        self.sendCode = sendCode ?? { email in
            guard let api = AppServices.shared.api else { throw APIClientError.missingBaseURL }
            try await api.authentication.requestPasswordReset(email: email)
        }
        email = usesSamples ? "example@email.com" : ""
        verificationCode = usesSamples ? "000000" : ""
    }

    var isEmailValid: Bool {
        email.range(of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
    }

    var isCodeValid: Bool {
        verificationCode.range(of: #"^[A-Za-z0-9]{6}$"#, options: .regularExpression) != nil
    }

    var canContinue: Bool {
        usesSamples ? isEmailValid && isPhoneVerified : isEmailValid && isCodeSent && isCodeValid
    }

    func updateEmail(_ value: String) {
        if value != email { isCodeSent = false }
        email = value.trimmingCharacters(in: .whitespaces)
    }

    func updateVerificationCode(_ value: String) {
        verificationCode = String(value.filter { $0.isLetter || $0.isNumber }.prefix(6))
    }

    func requestCode() async {
        guard isEmailValid, !isSending else { return }
        isSending = true
        defer { isSending = false }
        do {
            try await sendCode(email)
            isCodeSent = true
            message = "입력한 이메일로 인증번호를 보냈어요. 메일이 오지 않으면 스팸함을 확인해 주세요."
        } catch {
            message = Self.message(for: error, fallback: "인증번호를 보내지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }

    func continueLookup() -> (email: String, code: String)? {
        canContinue ? (email, verificationCode) : nil
    }

    static func message(for error: Error, fallback: String) -> String {
        if case let APIClientError.serverRejected(_, message, _) = error { return message }
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message { return message }
        return fallback
    }
}

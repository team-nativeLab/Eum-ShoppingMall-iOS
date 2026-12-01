import SwiftUI

@MainActor
final class SignUpViewModel: ObservableObject {
    private let sendEmailCode: (String) async throws -> Void
    private let confirmEmailCode: (String, String) async throws -> String
    private let registerAccount: (APIAuthSignupRequest) async throws -> Void

    init(
        sendEmailCode: ((String) async throws -> Void)? = nil,
        confirmEmailCode: ((String, String) async throws -> String)? = nil,
        registerAccount: ((APIAuthSignupRequest) async throws -> Void)? = nil
    ) {
        self.sendEmailCode = sendEmailCode ?? { email in
            guard let api = AppServices.shared.api?.authentication else { throw APIClientError.missingBaseURL }
            _ = try await api.sendEmailVerification(email: email)
        }
        self.confirmEmailCode = confirmEmailCode ?? { email, code in
            guard let api = AppServices.shared.api?.authentication else { throw APIClientError.missingBaseURL }
            let response = try await api.confirmEmailVerification(email: email, code: code)
            guard let token = response.verificationToken, !token.isEmpty else { throw APIClientError.invalidPayload }
            return token
        }
        self.registerAccount = registerAccount ?? { request in
            guard let api = AppServices.shared.api?.authentication else { throw APIClientError.missingBaseURL }
            _ = try await api.signUp(request)
        }
        if DebugLaunchState.matches("A-14b") { selectMemberType(isBusiness: true) }
    }

    @Published var email = "" {
        didSet {
            hasSentEmailVerification = false
            isEmailVerified = false
            emailVerificationToken = nil
            emailVerificationCode = ""
            if taxInvoiceEmailMatchesAccount { taxInvoiceEmail = email }
        }
    }
    @Published var password = ""
    @Published var passwordConfirmation = ""
    @Published var name = ""
    @Published var phoneNumber = ""
    @Published var emailVerificationCode = ""
    @Published private(set) var hasSentEmailVerification = false
    @Published private(set) var isEmailVerified = false
    @Published private(set) var isSendingEmailVerification = false
    @Published private(set) var isSubmitting = false
    @Published private(set) var isSignupComplete = false
    @Published private(set) var agreedToTerms = false
    @Published private(set) var agreedToPrivacy = false
    @Published private(set) var agreedToMarketing = false
    @Published private(set) var isBusinessMember = false
    @Published var businessRegistrationNumber = "" {
        didSet { isBusinessRegistrationVerified = false }
    }
    @Published var companyName = ""
    @Published var representativeName = ""
    @Published var businessType = ""
    @Published var taxInvoiceEmail = ""
    @Published private(set) var taxInvoiceEmailMatchesAccount = true
    @Published private(set) var isBusinessRegistrationVerified = false
    @Published var registrationCertificateName: String?

    private var emailVerificationToken: String?
    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var passwordIsValid: Bool {
        password.range(of: "^(?=.*[A-Za-z])(?=.*\\d).{8,64}$", options: .regularExpression) != nil
    }

    var canSubmit: Bool {
        isValidEmail(email) && isEmailVerified && passwordIsValid
            && password == passwordConfirmation && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (phoneNumber.isEmpty || phoneNumber.filter(\.isNumber).count >= 10)
            && agreedToTerms && agreedToPrivacy && !isSubmitting && !isBusinessMember
    }

    private func isValidEmail(_ value: String) -> Bool {
        value.range(of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
    }

    func selectMemberType(isBusiness: Bool) {
        isBusinessMember = isBusiness
        if isBusiness {
            businessRegistrationNumber = "000-00-00000"
            isBusinessRegistrationVerified = false
        }
    }

    func verifyBusinessRegistration() -> Bool {
        false
    }

    func setTaxInvoiceEmailMatchesAccount(_ matches: Bool) {
        taxInvoiceEmailMatchesAccount = matches
        if matches { taxInvoiceEmail = email }
    }

    func requestEmailVerification() async -> String {
        guard isValidEmail(normalizedEmail) else { return "올바른 이메일 주소를 입력해 주세요." }
        isEmailVerified = false
        emailVerificationToken = nil
        isSendingEmailVerification = true
        defer { isSendingEmailVerification = false }
        do {
            try await sendEmailCode(normalizedEmail)
            hasSentEmailVerification = true
            return "인증번호를 이메일로 보냈습니다. 받은 인증번호를 입력해 주세요. 이미 가입된 이메일인지 여부는 개인정보 보호를 위해 이 단계에서 안내하지 않습니다."
        } catch {
            return Self.message(for: error, fallback: "인증번호를 보내지 못했습니다. 잠시 후 다시 시도해 주세요.")
        }
    }

    func confirmEmailVerification() async -> String {
        guard emailVerificationCode.range(of: #"^[A-Za-z0-9]{6}$"#, options: .regularExpression) != nil else {
            return "이메일 인증번호 6자리를 입력해 주세요."
        }
        do {
            emailVerificationToken = try await confirmEmailCode(normalizedEmail, emailVerificationCode)
            isEmailVerified = true
            return "이메일 인증이 완료됐습니다."
        } catch {
            isEmailVerified = false
            emailVerificationToken = nil
            return Self.message(for: error, fallback: "인증번호를 확인하지 못했습니다. 다시 확인해 주세요.")
        }
    }

    func submit() async -> String {
        guard canSubmit, let emailVerificationToken else {
            if isBusinessMember { return "사업자 회원가입은 현재 회원가입 API에서 기업 정보를 지원하지 않아 제출할 수 없습니다." }
            return "필수 항목과 이메일 인증을 확인해 주세요."
        }
        isSubmitting = true
        defer { isSubmitting = false }
        let request = APIAuthSignupRequest(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: phoneNumber.isEmpty ? nil : phoneNumber,
            emailVerificationToken: emailVerificationToken,
            termsAgreed: agreedToTerms,
            privacyAgreed: agreedToPrivacy,
            marketingAgreed: agreedToMarketing
        )
        do {
            try await registerAccount(request)
            isSignupComplete = true
            return "회원가입이 완료됐습니다. 로그인해 주세요."
        } catch {
            return Self.message(for: error, fallback: "회원가입에 실패했습니다. 입력 내용을 확인해 주세요.")
        }
    }

    private static func message(for error: Error, fallback: String) -> String {
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message, !message.isEmpty {
            return message
        }
        if error is URLError { return "네트워크 연결을 확인한 뒤 다시 시도해 주세요." }
        return fallback
    }

    func toggleTerms() { agreedToTerms.toggle() }
    func agreeToTerms() { agreedToTerms = true }
    func togglePrivacy() { agreedToPrivacy.toggle() }
    func agreeToPrivacy() { agreedToPrivacy = true }
    func toggleMarketing() { agreedToMarketing.toggle() }

    func toggleAllAgreements() {
        let shouldAgree = !(agreedToTerms && agreedToPrivacy && agreedToMarketing)
        agreedToTerms = shouldAgree
        agreedToPrivacy = shouldAgree
        agreedToMarketing = shouldAgree
    }
}

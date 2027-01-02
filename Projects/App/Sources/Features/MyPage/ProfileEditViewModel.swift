import Combine
import Foundation

@MainActor
final class ProfileEditViewModel: ObservableObject {
    @Published private(set) var email = ""
    let businessNumber = ""

    @Published var name = ""
    @Published var phoneNumber = ""
    @Published var companyName = ""
    @Published var department = ""
    @Published var agreesToSMS = false
    @Published var agreesToEmail = false
    @Published private(set) var isSaving = false

    let businessNumberNotice = "사업자 정보 변경은 고객센터로 문의해 주세요."
    let marketingNotice = "현재 서버는 SMS·이메일별 동의 상태를 제공하지 않아 이 화면에서는 변경할 수 없습니다."
    let allowsPhoneNumberChange: Bool

    private let updateProfile: (String) async throws -> Void

    init(
        updateProfile: ((String) async throws -> Void)? = nil,
        allowsPhoneNumberChange: Bool? = nil
    ) {
        self.allowsPhoneNumberChange = allowsPhoneNumberChange ?? CatalogRepository.usesLocalSamples
        self.updateProfile = updateProfile ?? { name in
            _ = try await AppServices.shared.updateMyProfile(name: name)
        }
    }

    func load() async {
        await AccountStore.shared.reload()
        guard let profile = AccountStore.shared.profile else { return }
        email = profile.email ?? ""
        name = profile.name ?? ""
        phoneNumber = profile.phone ?? ""
    }

    func save() async -> String {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "이름을 입력해 주세요."
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await updateProfile(name.trimmingCharacters(in: .whitespacesAndNewlines))
            return "회원 정보가 저장됐습니다."
        } catch {
            return Self.message(for: error)
        }
    }

    private static func message(for error: Error) -> String {
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message, !message.isEmpty {
            return message
        }
        if error is URLError { return "네트워크 연결을 확인한 뒤 다시 시도해 주세요." }
        return "회원 정보를 저장하지 못했습니다. 다시 시도해 주세요."
    }
}

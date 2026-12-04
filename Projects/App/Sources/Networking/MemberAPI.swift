import Foundation

struct MemberAPI {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func me(accessToken: String) async throws -> APIMemberProfile {
        try await client.sendData(
            APIRequest<APIMemberProfile>(path: "api/v1/me", accessToken: accessToken)
        )
    }

    func updateProfile(
        name: String,
        phone: String?,
        accessToken: String
    ) async throws -> APIMemberProfile {
        let body = APIProfileUpdateRequest(name: name, phone: phone)
        let request = try APIRequest<APIMemberProfile>.json(
            path: "api/v1/me",
            method: .patch,
            body: body,
            accessToken: accessToken
        )
        return try await client.sendData(request)
    }

    func changePassword(
        currentPassword: String,
        newPassword: String,
        accessToken: String
    ) async throws {
        let body = APIPasswordChangeRequest(currentPassword: currentPassword, newPassword: newPassword)
        let request = try APIRequest<APIEmptyPayload>.json(
            path: "api/v1/me/password",
            method: .patch,
            body: body,
            accessToken: accessToken
        )
        _ = try await client.send(request)
    }

    /// GET /api/v1/me/withdrawal-check — 탈퇴 가능 여부, 막는 주문 수, 비밀번호 필요 여부.
    func withdrawalCheck(accessToken: String) async throws -> APIWithdrawalCheck {
        try await client.sendData(
            APIRequest<APIWithdrawalCheck>(path: "api/v1/me/withdrawal-check", accessToken: accessToken)
        )
    }

    /// DELETE /api/v1/me — 회원 탈퇴. 소셜 전용 계정은 password를 비운다. reason ≤ 50자, reasonDetail ≤ 500자.
    func withdraw(password: String?, reason: String?, reasonDetail: String?, accessToken: String) async throws {
        let request = try APIRequest<APIEmptyPayload>.json(
            path: "api/v1/me",
            method: .delete,
            body: APIAccountWithdrawalRequest(password: password, reason: reason, reasonDetail: reasonDetail),
            accessToken: accessToken
        )
        _ = try await client.send(request)
    }
}

struct APIWithdrawalCheck: Decodable, Equatable {
    let withdrawable: Bool
    let activeOrderCount: Int
    let passwordRequired: Bool
}

struct APIMemberProfile: Decodable {
    let id: Int64?
    let email: String?
    let name: String?
    let phone: String?
    let role: String?
    let hasPassword: Bool?
    let joinedAt: String?
    let marketingAgreed: Bool?
}

struct APIProfileUpdateRequest: Encodable {
    let name: String
    let phone: String?
}

struct APIPasswordChangeRequest: Encodable {
    let currentPassword: String
    let newPassword: String
}

struct APIAccountWithdrawalRequest: Encodable {
    let password: String?
    let reason: String?
    let reasonDetail: String?
}

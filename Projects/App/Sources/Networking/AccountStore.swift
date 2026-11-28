import Foundation

/// The signed-in member, loaded from `GET /api/v1/me`. Token refresh is handled by `AppAuthSession`.
@MainActor
final class AccountStore: ObservableObject {
    static let shared = AccountStore()

    @Published private(set) var profile: APIMemberProfile?

    private let isSignedIn: () async -> Bool
    private let fetchProfile: () async throws -> APIMemberProfile
    private let signOut: () async -> Void

    init(
        isSignedIn: @escaping () async -> Bool,
        fetchProfile: @escaping () async throws -> APIMemberProfile,
        signOut: @escaping () async -> Void
    ) {
        self.isSignedIn = isSignedIn
        self.fetchProfile = fetchProfile
        self.signOut = signOut
    }

    private convenience init() {
        let session = AppServices.shared.authSession
        let member = AppServices.shared.api?.member
        self.init(
            isSignedIn: { await session?.isSignedIn ?? false },
            fetchProfile: {
                guard let session, let member else { throw APIClientError.missingBaseURL }
                return try await session.authorized { token in try await member.me(accessToken: token) }
            },
            signOut: { await session?.logout() }
        )
    }

    /// The member's name for greetings; nil until a profile is loaded.
    var displayName: String? {
        guard let name = profile?.name, !name.isEmpty else { return nil }
        return name
    }

    /// Guest state to use at launch. Local sample runs (UI tests, previews, Figma capture) keep `localDefault`.
    func launchGuestState(localDefault: Bool) async -> Bool {
        if CatalogRepository.usesLocalSamples { return localDefault }
        return !(await restore())
    }

    /// Restores a stored session. Returns true when the member is still signed in.
    @discardableResult
    func restore() async -> Bool {
        guard await isSignedIn() else {
            profile = nil
            return false
        }
        await reload()
        return await isSignedIn()
    }

    /// Reloads the profile. Network failures keep the previous profile; an expired session clears it.
    func reload() async {
        do {
            profile = try await fetchProfile()
        } catch {
            if !(await isSignedIn()) { profile = nil }
        }
    }

    func logout() async {
        await signOut()
        profile = nil
    }
}

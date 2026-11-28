import XCTest
@testable import EumShoppingMall

@MainActor
final class AccountStoreTests: XCTestCase {
    private var signedIn = true
    private var profileResult: Result<APIMemberProfile, Error> = .success(AccountStoreTests.profile(name: "김안전"))
    private var signOutCount = 0

    private func makeStore() -> AccountStore {
        AccountStore(
            isSignedIn: { [unowned self] in signedIn },
            fetchProfile: { [unowned self] in try profileResult.get() },
            signOut: { [unowned self] in signOutCount += 1; signedIn = false }
        )
    }

    private static func profile(name: String?) -> APIMemberProfile {
        APIMemberProfile(
            id: 1, email: "member@example.com", name: name, phone: nil, role: "USER",
            hasPassword: true, joinedAt: nil, marketingAgreed: false
        )
    }

    func testRestoreWithoutStoredSessionStaysGuest() async {
        signedIn = false
        let store = makeStore()

        let isSignedIn = await store.restore()

        XCTAssertFalse(isSignedIn)
        XCTAssertNil(store.profile)
    }

    func testRestoreLoadsProfileForStoredSession() async {
        let store = makeStore()

        let isSignedIn = await store.restore()

        XCTAssertTrue(isSignedIn)
        XCTAssertEqual(store.displayName, "김안전")
    }

    func testNetworkFailureKeepsPreviousProfile() async {
        let store = makeStore()
        await store.reload()
        profileResult = .failure(URLError(.notConnectedToInternet))

        await store.reload()

        XCTAssertEqual(store.displayName, "김안전")
    }

    func testExpiredSessionClearsProfile() async {
        let store = makeStore()
        await store.reload()
        signedIn = false
        profileResult = .failure(APIClientError.httpFailure(statusCode: 401, payload: nil))

        await store.reload()

        XCTAssertNil(store.profile)
    }

    func testLogoutSignsOutAndClearsProfile() async {
        let store = makeStore()
        await store.reload()

        await store.logout()

        XCTAssertEqual(signOutCount, 1)
        XCTAssertNil(store.profile)
    }

    func testEmptyNameHasNoDisplayName() async {
        profileResult = .success(Self.profile(name: ""))
        let store = makeStore()

        await store.reload()

        XCTAssertNil(store.displayName)
    }
}

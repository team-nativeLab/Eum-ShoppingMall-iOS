import Foundation

/// Decides which withdrawal screen opens from 내 정보 → 회원 탈퇴.
enum AccountWithdrawalEntry {
    /// Orders still in progress in the sample data; debug-screen routes start from this count.
    static var sampleActiveOrderCount: Int {
        OrderHistoryItem.samples.filter { $0.status != .delivered }.count
    }

    /// Asks `GET /api/v1/me/withdrawal-check`; UI-test and debug-screen runs keep the sample orders
    /// so Figma captures stay stable.
    @MainActor
    static func resolve() async throws -> (route: HomeModalRoute, activeOrderCount: Int) {
        guard !CatalogRepository.usesLocalSamples else {
            let count = sampleActiveOrderCount
            return (count > 0 ? .accountWithdrawalBlocked : .accountWithdrawalNotice, count)
        }
        let check = try await AppServices.shared.myWithdrawalCheck()
        return (check.withdrawable ? .accountWithdrawalNotice : .accountWithdrawalBlocked, check.activeOrderCount)
    }
}

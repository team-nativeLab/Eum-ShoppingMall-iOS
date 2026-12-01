import Combine
import Foundation

struct ShippingAddress: Identifiable, Equatable {
    let id: String
    var name: String
    var recipient: String
    var phoneNumber: String
    var postalAddress: String
    var detailAddress: String
    var isDefault: Bool
}

@MainActor
final class AddressesViewModel: ObservableObject {
    @Published private(set) var addresses: [ShippingAddress]
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let usesLocalSamples: Bool

    static let samples = [
        ShippingAddress(
            id: "address-1", name: "배송지명", recipient: "홍길동", phoneNumber: "010-0000-0000",
            postalAddress: "(00000)", detailAddress: "주소 상세주소", isDefault: true
        ),
        ShippingAddress(
            id: "address-2", name: "배송지명", recipient: "홍길동", phoneNumber: "010-0000-0000",
            postalAddress: "(00000)", detailAddress: "주소 상세주소", isDefault: false
        ),
        ShippingAddress(
            id: "address-3", name: "배송지명", recipient: "홍길동", phoneNumber: "010-0000-0000",
            postalAddress: "(00000)", detailAddress: "주소 상세주소", isDefault: false
        )
    ]

    init(addresses: [ShippingAddress]? = nil, usesLocalSamples: Bool? = nil) {
        let usesLocalSamples = usesLocalSamples ?? CatalogRepository.usesLocalSamples
        self.usesLocalSamples = usesLocalSamples
        self.addresses = addresses ?? (usesLocalSamples && !AccountSampleData.isEmpty ? Self.samples : [])
    }

    let addressLimitNotice = "배송지 정보는 계정과 연동됩니다. 배송 요청사항은 현재 서버 API에서 저장할 수 없습니다."

    func load() async {
        guard !usesLocalSamples else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let response = try await AppServices.shared.myAddresses()
            addresses = response.compactMap(Self.mapAddress)
            errorMessage = nil
        } catch {
            errorMessage = Self.message(for: error, fallback: "배송지를 불러오지 못했습니다.")
        }
    }

    func setDefault(addressID: String) async -> String? {
        guard let address = addresses.first(where: { $0.id == addressID }) else { return nil }
        if usesLocalSamples {
            addresses = addresses.map { item in
                var updated = item
                updated.isDefault = item.id == addressID
                return updated
            }
            return nil
        }
        guard let id = Int64(addressID) else { return "서버 배송지 ID를 확인할 수 없습니다." }
        return await saveOnServer(address, addressID: id)
    }

    func delete(addressID: String) async -> String? {
        guard addresses.contains(where: { $0.id == addressID }) else { return nil }
        guard !usesLocalSamples else {
            addresses.removeAll { $0.id == addressID }
            return nil
        }
        guard let id = Int64(addressID) else { return "서버 배송지 ID를 확인할 수 없습니다." }
        do {
            try await AppServices.shared.deleteMyAddress(id: id)
            addresses.removeAll { $0.id == addressID }
            errorMessage = nil
            return nil
        } catch {
            return Self.message(for: error, fallback: "배송지를 삭제하지 못했습니다.")
        }
    }

    func save(_ address: ShippingAddress) async -> String? {
        if usesLocalSamples {
            saveLocally(address)
            return nil
        }
        return await saveOnServer(address, addressID: Int64(address.id))
    }

    private func saveOnServer(_ address: ShippingAddress, addressID: Int64?) async -> String? {
        let request = APIMemberAddressRequest(
            label: address.name,
            recipient: address.recipient,
            recipientPhone: address.phoneNumber,
            zipCode: address.postalAddress.filter(\.isNumber),
            address: address.detailAddress,
            addressDetail: nil,
            isDefault: address.isDefault
        )
        do {
            _ = try await AppServices.shared.saveMyAddress(request, addressID: addressID)
            await load()
            errorMessage = nil
            return nil
        } catch {
            return Self.message(for: error, fallback: "배송지를 저장하지 못했습니다.")
        }
    }

    private func saveLocally(_ address: ShippingAddress) {
        if let index = addresses.firstIndex(where: { $0.id == address.id }) {
            addresses[index] = address
        } else {
            addresses.append(address)
        }
        if address.isDefault {
            addresses = addresses.map { item in
                var updated = item
                updated.isDefault = item.id == address.id
                return updated
            }
        }
    }

    private static func mapAddress(_ response: APIMemberAddressResponse) -> ShippingAddress? {
        guard let id = response.id else { return nil }
        let postalAddress = response.zipCode.map { "(\($0))" } ?? ""
        let detailAddress = [response.address, response.addressDetail]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return ShippingAddress(
            id: String(id),
            name: response.label ?? "배송지",
            recipient: response.recipient ?? "",
            phoneNumber: response.recipientPhone ?? "",
            postalAddress: postalAddress,
            detailAddress: detailAddress,
            isDefault: response.isDefault ?? false
        )
    }

    private static func message(for error: Error, fallback: String) -> String {
        if case let APIClientError.httpFailure(_, payload) = error, let message = payload?.message, !message.isEmpty {
            return message
        }
        if error is URLError { return "네트워크 연결을 확인한 뒤 다시 시도해 주세요." }
        return fallback
    }
}

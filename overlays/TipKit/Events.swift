// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Tips {
    public struct EmptyDonation: Codable, Sendable {}

    public struct Event<DonationInfo>: Identifiable, Sendable
    where DonationInfo: Decodable, DonationInfo: Encodable, DonationInfo: Sendable {
        public typealias ID = String
        public var id: String { identifier }
        private let identifier: String

        public init(id: String) where DonationInfo == EmptyDonation { identifier = id }
        public init(id: String) { identifier = id }

        public var donations: [Donation] {
            Store.shared.donations(id).compactMap { try? JSONDecoder().decode(Donation.self, from: $0) }
        }
    }
}

extension Tips.Event {
    @dynamicMemberLookup public struct Donation: Codable, Sendable {
        public let date: Date
        private let info: DonationInfo

        fileprivate init(_ info: DonationInfo) {
            date = Date()
            self.info = info
        }

        public subscript<Value>(dynamicMember keyPath: KeyPath<DonationInfo, Value>) -> Value {
            info[keyPath: keyPath]
        }
    }

    public func donate() async where DonationInfo == Tips.EmptyDonation {
        await donate(Tips.EmptyDonation())
    }

    public func sendDonation(_ completion: (@Sendable () -> Void)? = nil)
    where DonationInfo == Tips.EmptyDonation {
        Task {
            await donate()
            completion?()
        }
    }

    public func donate(_ donation: DonationInfo) async {
        do {
            Store.shared.donate(id, try JSONEncoder().encode(Donation(donation)))
        } catch {
            NSLog("TipKit: donation to %@ is not encodable: %@", id, String(describing: error))
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import Foundation

extension Tips {
    public struct ParameterOption: Sendable {
        /// The value starts from its default in every process and is not saved.
        public static var transient: ParameterOption { ParameterOption() }
    }

    /// A value that tip rules depend on. It is saved in the tips datastore, and it cannot be
    /// changed before configure().
    public struct Parameter<Value>: Identifiable, Sendable
    where Value: Decodable, Value: Encodable, Value: Sendable {
        public let id: String
        private let defaultValue: Value
        private let isTransient: Bool

        public init<Owner>(_ owner: Owner.Type, _ name: String, _ defaultValue: Value,
                           _ options: ParameterOption...) {
            id = "\(String(reflecting: owner)).\(name)"
            self.defaultValue = defaultValue
            // .transient is the only option.
            isTransient = !options.isEmpty
        }

        public var wrappedValue: Value {
            get {
                // A saved value that no longer decodes as Value reads as the default.
                Store.shared.parameterValue(id, transient: isTransient)
                    .flatMap { try? JSONDecoder().decode(Value.self, from: $0) } ?? defaultValue
            }
            nonmutating set {
                do {
                    Store.shared.setParameterValue(id, try JSONEncoder().encode(newValue), transient: isTransient)
                } catch {
                    NSLog("TipKit: parameter %@ is not encodable: %@", id, String(describing: error))
                }
            }
        }
    }
}

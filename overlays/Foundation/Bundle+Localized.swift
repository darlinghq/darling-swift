//===----------------------------------------------------------------------===//
//
// This source file is part of the darling-swift project.
// Licensed under Apache License v2.0 with Runtime Library Exception
//
//===----------------------------------------------------------------------===//

// Written for Darling from Apple's documentation (see DARLING-CHANGES.md).

@available(macOS 15.4, iOS 18.4, tvOS 18.4, watchOS 11.4, *)
extension Bundle {
    /// The string for `key` in `tableName` of the localization that suits `localizations`, given in order of preference.
    public func localizedString(forKey key: String, value: String?, table tableName: String?, localizations: [Locale.Language]) -> String {
        __localizedString(forKey: key, value: value, table: tableName, localizations: localizations.map(\.minimalIdentifier))
    }
}

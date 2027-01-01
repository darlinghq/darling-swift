// Copyright (C) 2026 Lubos Dolezel
//
// The translationTask view modifier of the _Translation_SwiftUI framework, written from Apple's public documentation.
// The action runs with a session when the view appears and again when the configuration changes, as long as there is a
// configuration. Darling has no translation engine, so the session's operations fail with the errors of the
// Translation framework.

import Foundation
import SwiftUI
import Translation

extension View {
    nonisolated public func translationTask(
        _ configuration: TranslationSession.Configuration?,
        action: @escaping (_ session: TranslationSession) async -> Void
    ) -> some View {
        task(id: configuration) {
            guard let configuration else { return }
            await action(TranslationSession(installedSource: configuration.source ?? Locale.current.language,
                                            target: configuration.target,
                                            preferredStrategy: configuration.preferredStrategy))
        }
    }
}

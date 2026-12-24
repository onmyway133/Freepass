//
//  AutoFillStatus.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AuthenticationServices
import Observation

@Observable
final class AutoFillStatus {
    private(set) var isEnabled = false

    func refresh() async {
        let wasEnabled = isEnabled
        isEnabled = await ASCredentialIdentityStore.shared.state().isEnabled
        if isEnabled, !wasEnabled { VaultStore.shared.suggestPasskeys() }
    }

    func turnOn() async {
        if await !ASSettingsHelper.requestToTurnOnCredentialProviderExtension() {
            try? await ASSettingsHelper.openCredentialProviderAppSettings()
        }
        await refresh()
    }
}

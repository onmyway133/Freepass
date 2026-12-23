//
//  Settings.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Combine
import SwiftUI

final class Settings: ObservableObject {
    static let shared = Settings()

    @AppStorage("clipboard.clearAfter") var clipboardClearSeconds = 30
    @AppStorage("lock.idleMinutes") var autoLockMinutes = 5
    @AppStorage("lock.onSleep") var locksOnSleep = true
    @AppStorage("lock.onHide") var locksOnHide = false
    @AppStorage("privacy.hideFromCapture") var hidesFromScreenCapture = true
    @AppStorage("sync.icloud") var syncsWithICloud = true
    @AppStorage("appearance.unlockAnimation") var playsUnlockAnimation = true
    @AppStorage("reminders.enabled") var remindsBeforeExpiry = true
    @AppStorage("reminders.leadDays") var reminderLeadDays = 7
    @AppStorage("agent.enabled") var agentAccessEnabled = true
    @AppStorage("agent.readsValues") var agentsCanReadValues = false
}

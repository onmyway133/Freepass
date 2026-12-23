//
//  LockMonitor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import UIKit

final class LockMonitor {
    static let shared = LockMonitor()

    private let shield = PrivacyShield()
    private var observers: [NSObjectProtocol] = []
    private var leftAt: ContinuousClock.Instant?

    func start() {
        guard observers.isEmpty else { return }
        observe(UIApplication.willResignActiveNotification) { monitor in
            if LockService.shared.isUnlocked { monitor.shield.show() }
        }
        observe(UIApplication.didBecomeActiveNotification) { monitor in
            monitor.shield.hide()
        }
        observe(UIApplication.didEnterBackgroundNotification) { monitor in
            monitor.leftAt = .now
            if Settings.shared.locksOnHide { LockService.shared.lock() }
        }
        observe(UIApplication.willEnterForegroundNotification) { monitor in
            monitor.returnToForeground()
        }
    }

    private func returnToForeground() {
        let minutes = Settings.shared.autoLockMinutes
        if minutes > 0, let leftAt, leftAt.duration(to: .now) >= .seconds(minutes * 60) {
            LockService.shared.lock()
        } else {
            Task { await VaultStore.shared.reloadFromKeychain() }
        }
        leftAt = nil
    }

    private func observe(_ name: Notification.Name, perform: @escaping @MainActor (LockMonitor) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { perform(LockMonitor.shared) }
        })
    }
}

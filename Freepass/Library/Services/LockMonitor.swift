//
//  LockMonitor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit

final class LockMonitor {
    static let shared = LockMonitor()

    private var idleTask: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var eventMonitor: Any?

    func start() {
        guard observers.isEmpty else { return }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { LockService.shared.lockIfSettingAllows() }
            })
        }
        let distributed = DistributedNotificationCenter.default()
        observers.append(distributed.addObserver(
            forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { LockService.shared.lockIfSettingAllows() }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didHideNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                if Settings.shared.locksOnHide { LockService.shared.lock() }
            }
        })

        eventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel]
        ) { event in
            MainActor.assumeIsolated { LockService.shared.noteActivity() }
            return event
        }

        idleTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                LockService.shared.lockIfIdle()
            }
        }
    }
}

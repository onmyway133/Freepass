//
//  LockService.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import LocalAuthentication
import Observation

@Observable
final class LockService {
    enum Phase: Equatable {
        case locked
        case authenticating
        case opening
        case unlocked
    }

    static let shared = LockService()

    private(set) var phase: Phase = .locked
    var errorMessage: String?

    var isUnlocked: Bool { phase == .unlocked || phase == .opening }

    private let store: VaultStore
    private var hasPromptedAtLaunch = false
    private var lastActivity = Date()
    private var idleTask: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var eventMonitor: Any?

    init(store: VaultStore = .shared) {
        self.store = store
    }

    func unlock() async {
        guard phase == .locked else { return }
        phase = .authenticating
        errorMessage = nil
        do {
            try await Self.authenticate(reason: "unlock your vault")
            await store.load()
            phase = .opening
            noteActivity()
        } catch {
            phase = .locked
            if !Self.isCancellation(error) {
                errorMessage = error.localizedDescription
            }
        }
    }

    #if DEBUG
    func unlockDemo() {
        guard phase == .locked else { return }
        errorMessage = nil
        store.loadDemo()
        phase = .opening
        noteActivity()
    }

    static var isDemoLaunch: Bool {
        UserDefaults.standard.bool(forKey: "FreepassDemo")
    }
    #endif

    func consumeLaunchPrompt() -> Bool {
        defer { hasPromptedAtLaunch = true }
        return !hasPromptedAtLaunch
    }

    func finishOpening() {
        if phase == .opening {
            phase = .unlocked
        }
    }

    func lock() {
        guard phase != .locked else { return }
        store.clear()
        ClipboardService.shared.clearIfOurs()
        phase = .locked
    }

    nonisolated static func authenticate(reason: String, timeout: Duration? = nil) async throws {
        nonisolated(unsafe) let context = LAContext()
        context.localizedFallbackTitle = "Use Password"
        let expiry = timeout.map { timeout in
            Task {
                try await Task.sleep(for: timeout)
                context.invalidate()
            }
        }
        defer { expiry?.cancel() }
        try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
    }

    nonisolated static func isCancellation(_ error: Error) -> Bool {
        guard let error = error as? LAError else { return false }
        return [.userCancel, .systemCancel, .appCancel].contains(error.code)
    }

    func startMonitoring() {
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

        idleTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                self?.lockIfIdle()
            }
        }
    }

    func noteActivity() {
        lastActivity = .now
    }

    private func lockIfSettingAllows() {
        if Settings.shared.locksOnSleep { lock() }
    }

    private func lockIfIdle() {
        let minutes = Settings.shared.autoLockMinutes
        guard minutes > 0, isUnlocked else { return }
        if Date.now.timeIntervalSince(lastActivity) >= Double(minutes) * 60 {
            lock()
        }
    }
}

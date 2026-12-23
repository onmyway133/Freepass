//
//  MobileAppDelegate.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import UIKit

final class MobileAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        LockMonitor.shared.start()
        _ = ReminderService.shared
        Task.detached { SharedItemInbox.cleanUpTemporaryFiles() }
        return true
    }
}

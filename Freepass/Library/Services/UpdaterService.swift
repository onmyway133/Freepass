//
//  UpdaterService.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Sparkle
import SwiftUI

final class UpdaterService {
    static let shared = UpdaterService()

    private let controller = SPUStandardUpdaterController(
        startingUpdater: false,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    var automaticallyChecksForUpdates: Binding<Bool> {
        Binding(
            get: { self.controller.updater.automaticallyChecksForUpdates },
            set: { self.controller.updater.automaticallyChecksForUpdates = $0 }
        )
    }

    func start() {
        let isDemo = UserDefaults.standard.bool(forKey: "FreepassDemo")
        let isTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        guard !isDemo, !isTest else { return }
        controller.startUpdater()
    }

    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}

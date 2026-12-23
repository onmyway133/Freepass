//
//  ExportModel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class ExportModel: Identifiable {
    enum Stage {
        case ready
        case working
        case finished(URL, itemCount: Int)
    }

    private(set) var stage: Stage = .ready
    private(set) var errorMessage: String?
    var passphrase = PassphraseSeal.suggestedPassphrase()

    var isBusy: Bool {
        if case .working = stage { return true }
        return false
    }

    var canExport: Bool {
        !isBusy && passphrase.count >= PassphraseSeal.minimumPassphraseLength
    }

    func start(from store: VaultStore, chooseDestination: @escaping () async -> URL?) {
        guard canExport, !store.isDemo else { return }
        stage = .working
        errorMessage = nil
        let passphrase = passphrase
        Task {
            do {
                try await LockService.authenticate(reason: "export all your data")
                guard let url = await chooseDestination(),
                      !store.isDemo, let backup = store.backup() else {
                    stage = .ready
                    return
                }
                try await Self.write(backup, to: url, passphrase: passphrase)
                finish(url, itemCount: backup.items.count)
            } catch {
                stage = .ready
                if !LockService.isCancellation(error) { errorMessage = error.localizedDescription }
            }
        }
    }

    func finish(_ url: URL, itemCount: Int) {
        stage = .finished(url, itemCount: itemCount)
    }

    nonisolated static func write(
        _ backup: VaultBackup, to url: URL, passphrase: String, iterations: Int = PassphraseSeal.iterations
    ) async throws {
        try await Task.detached {
            try backup.seal(passphrase: passphrase, iterations: iterations).write(to: url, options: .atomic)
        }.value
    }
}

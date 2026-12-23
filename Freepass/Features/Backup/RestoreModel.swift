//
//  RestoreModel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import Observation

@Observable
final class RestoreModel: Identifiable {
    enum Stage {
        case choosing
        case locked
        case opening
        case review(VaultBackup)
        case restoring(done: Int, total: Int)
        case finished(RestorePlan)
    }

    private(set) var stage: Stage = .choosing
    private(set) var file: SharedItemInbox.File?
    private(set) var errorMessage: String?
    var passphrase = ""

    init(file: SharedItemInbox.File? = nil) {
        self.file = file
        if file != nil { stage = .locked }
    }

    var isBusy: Bool {
        switch stage {
        case .opening, .restoring: true
        case .choosing, .locked, .review, .finished: false
        }
    }

    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.freepassBackup]
        panel.message = "Choose a .freepassbackup file"
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            file = .init(name: url.lastPathComponent, data: try Data(contentsOf: url))
            errorMessage = nil
            stage = .locked
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func open() {
        guard case .locked = stage, let data = file?.data, !passphrase.isEmpty else { return }
        stage = .opening
        errorMessage = nil
        let passphrase = passphrase
        Task {
            do {
                let backup = try await Task.detached { try VaultBackup.open(data, passphrase: passphrase) }.value
                self.passphrase = ""
                stage = .review(backup)
            } catch {
                errorMessage = error.localizedDescription
                stage = .locked
            }
        }
    }

    func plan(for backup: VaultBackup, in store: VaultStore) -> RestorePlan {
        guard let current = store.backup() else {
            return RestorePlan(.init(vaults: [], folders: [], tags: [], items: []), into: backup)
        }
        return RestorePlan(backup, into: current)
    }

    func start(in store: VaultStore) {
        guard case .review(let backup) = stage else { return }
        let plan = plan(for: backup, in: store)
        errorMessage = nil
        stage = .restoring(done: 0, total: plan.items.count)
        Task {
            do {
                try await store.restore(plan) { done in
                    stage = .restoring(done: done, total: plan.items.count)
                }
                stage = .finished(plan)
            } catch {
                errorMessage = "The restore stopped: \(error.localizedDescription) Restore again to add the rest."
                stage = .review(backup)
            }
        }
    }
}

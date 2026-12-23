//
//  ImportModel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import Observation
import UniformTypeIdentifiers

@Observable
final class ImportModel: Identifiable {
    enum Stage {
        case choosing
        case reading
        case review(ImportBatch)
        case importing(done: Int, total: Int)
        case finished(ImportPlan, ImportBatch)
    }

    private(set) var stage: Stage = .choosing
    private(set) var fileName = ""
    private(set) var fileURL: URL?
    private(set) var errorMessage: String?
    var vaultID: Vault.ID

    init(vaultID: Vault.ID) {
        self.vaultID = vaultID
    }

    var isBusy: Bool {
        switch stage {
        case .reading, .importing: true
        case .choosing, .review, .finished: false
        }
    }

    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json, .commaSeparatedText, .zip] + [UTType(filenameExtension: "1pux")].compactMap { $0 }
        panel.message = "Choose the file you exported"
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        fileURL = url
        read(name: url.lastPathComponent) {
            try Data(contentsOf: url, options: .mappedIfSafe)
        }
    }

    func read(_ data: Data, name: String) {
        read(name: name) { data }
    }

    private func read(name: String, load: @escaping @Sendable () throws -> Data) {
        stage = .reading
        fileName = name
        errorMessage = nil
        Task {
            do {
                let batch = try await Task.detached { try VaultImporter.read(load()) }.value
                stage = .review(batch)
            } catch {
                errorMessage = error.localizedDescription
                stage = .choosing
            }
        }
    }

    func plan(for batch: ImportBatch, in store: VaultStore) -> ImportPlan {
        ImportPlan(batch, into: vaultID, items: store.items, folders: store.folders)
    }

    func start(in store: VaultStore) {
        guard case .review(let batch) = stage else { return }
        let plan = plan(for: batch, in: store)
        errorMessage = nil
        stage = .importing(done: 0, total: plan.items.count)
        Task {
            do {
                try await store.importItems(plan) { done in
                    stage = .importing(done: done, total: plan.items.count)
                }
                stage = .finished(plan, batch)
            } catch {
                errorMessage = "The import stopped: \(error.localizedDescription) Import again to add the rest."
                stage = .review(batch)
            }
        }
    }
}

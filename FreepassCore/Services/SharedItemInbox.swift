//
//  SharedItemInbox.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class SharedItemInbox {
    static let shared = SharedItemInbox()

    struct File: Identifiable {
        let id = UUID()
        let name: String
        let data: Data
    }

    var pending: File?
    var pendingBackup: File?

    func receive(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            VaultStore.shared.errorMessage = "Couldn't read “\(url.lastPathComponent)”."
            return
        }
        let file = File(name: url.lastPathComponent, data: data)
        if url.pathExtension.lowercased() == VaultBackup.fileExtension {
            pendingBackup = file
        } else {
            pending = file
        }
    }

    nonisolated static func cleanUpTemporaryFiles() {
        let temp = FileManager.default.temporaryDirectory
        let contents = (try? FileManager.default.contentsOfDirectory(at: temp, includingPropertiesForKeys: nil)) ?? []
        for url in contents where url.lastPathComponent.hasPrefix("Share-") {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

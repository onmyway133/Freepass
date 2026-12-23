//
//  ExportModel+panel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit

extension ExportModel {
    static func chooseDestination() async -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.freepassBackup]
        panel.nameFieldStringValue = VaultBackup.fileName()
        panel.message = "Choose where to save the encrypted backup"
        panel.prompt = "Export"
        return await panel.begin() == .OK ? panel.url : nil
    }
}

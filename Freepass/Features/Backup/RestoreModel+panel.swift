//
//  RestoreModel+panel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit

extension RestoreModel {
    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.freepassBackup]
        panel.message = "Choose a .freepassbackup file"
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        choose(url)
    }
}

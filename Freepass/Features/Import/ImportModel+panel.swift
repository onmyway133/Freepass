//
//  ImportModel+panel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit

extension ImportModel {
    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.fileTypes
        panel.message = "Choose the file you exported"
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        open(url)
    }
}

//
//  AppCommands.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct AppCommands: Commands {
    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Lock Vault") {
                LockService.shared.lock()
            }
            .keyboardShortcut("l", modifiers: [.command, .control])
        }
    }
}

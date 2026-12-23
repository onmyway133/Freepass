//
//  ClipboardService.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Observation
import UIKit
import UniformTypeIdentifiers

@Observable
final class ClipboardService {
    enum Kind {
        case secret
        case generatedSecret
        case plain
    }

    static let shared = ClipboardService()

    private(set) var lastCopiedLabel: String?
    private(set) var lastCopiedAt: Date?

    private let pasteboard: UIPasteboard

    init(pasteboard: UIPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    func copy(_ value: String, label: String, kind: Kind) {
        var options: [UIPasteboard.OptionsKey: Any] = [:]
        if kind != .plain {
            options[.localOnly] = true
            let seconds = Settings.shared.clipboardClearSeconds
            if seconds > 0 { options[.expirationDate] = Date.now.addingTimeInterval(Double(seconds)) }
        }
        pasteboard.setItems([[UTType.utf8PlainText.identifier: value]], options: options)
        lastCopiedLabel = label
        lastCopiedAt = .now
    }

    func clearIfOurs() {}
}

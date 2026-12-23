//
//  QRCodeReader+pasteboard.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit

nonisolated extension QRCodeReader {
    static func oneTimePasswordLink(in image: NSImage) -> String? {
        image.tiffRepresentation.flatMap(oneTimePasswordLink(in:))
    }

    static func oneTimePasswordFromPasteboard(_ pasteboard: NSPasteboard = .general) -> String? {
        if let image = NSImage(pasteboard: pasteboard), let link = oneTimePasswordLink(in: image) {
            return link
        }
        if let text = pasteboard.string(forType: .string), OneTimePassword(text) != nil {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return nil
    }
}

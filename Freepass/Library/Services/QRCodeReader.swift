//
//  QRCodeReader.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import CoreImage

nonisolated enum QRCodeReader {
    static func messages(in image: NSImage) -> [String] {
        guard let tiff = image.tiffRepresentation, let ciImage = CIImage(data: tiff) else { return [] }
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        return (detector?.features(in: ciImage) ?? [])
            .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    }

    static func oneTimePasswordLink(in image: NSImage) -> String? {
        messages(in: image).first { OneTimePassword($0) != nil }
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

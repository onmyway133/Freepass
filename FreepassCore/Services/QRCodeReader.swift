//
//  QRCodeReader.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CoreImage
import Foundation

nonisolated enum QRCodeReader {
    static func messages(in data: Data) -> [String] {
        guard let image = CIImage(data: data) else { return [] }
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        return (detector?.features(in: image) ?? [])
            .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    }

    static func oneTimePasswordLink(in data: Data) -> String? {
        messages(in: data).first { OneTimePassword($0) != nil }
    }
}

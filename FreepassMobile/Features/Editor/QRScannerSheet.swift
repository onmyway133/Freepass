//
//  QRScannerSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AVFoundation
import SwiftUI

struct QRScannerSheet: View {
    let onCode: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var isAllowed: Bool?

    var body: some View {
        NavigationStack {
            Group {
                if isAllowed == true {
                    QRScanner { code in
                        onCode(code)
                        dismiss()
                    }
                    .ignoresSafeArea()
                } else if isAllowed == false {
                    EmptyState(emoji: "camera", title: "Camera access is off", message: "Turn it on in Settings to scan a QR code, or pick a photo instead.") {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                        .buttonStyle(.glassProminent)
                    }
                }
            }
            .navigationTitle("Scan QR Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
            }
        }
        .task { isAllowed = await AVCaptureDevice.requestAccess(for: .video) }
    }
}

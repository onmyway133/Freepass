//
//  CodeSetupEditor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import PhotosUI
import SwiftUI

struct CodeSetupEditor: View {
    let label: String
    @Binding var value: String
    @State private var photo: PhotosPickerItem?
    @State private var showsPhotos = false
    @State private var showsScanner = false
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                SecureField("Setup key or otpauth:// link", text: $value)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            if let otp = OneTimePassword(value) {
                liveCode(otp)
            } else {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        if QRScanner.isAvailable {
                            Button("Scan QR Code", systemImage: "qrcode.viewfinder") { showsScanner = true }
                        }
                        Button("From Photo", systemImage: "photo") { showsPhotos = true }
                    }
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                if let warning {
                    Text(warning)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .photosPicker(isPresented: $showsPhotos, selection: $photo, matching: .images)
        .onChange(of: photo) { _, photo in
            guard let photo else { return }
            self.photo = nil
            Task { apply(try? await photo.loadTransferable(type: Data.self).flatMap(QRCodeReader.oneTimePasswordLink(in:))) }
        }
        .fullScreenCover(isPresented: $showsScanner) {
            QRScannerSheet { apply($0) }
        }
    }

    private var warning: String? {
        if let message { return message }
        return value.isEmpty ? nil : "This isn't a valid setup key yet."
    }

    private func liveCode(_ otp: OneTimePassword) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack {
                Text(OneTimePassword.formatted(otp.code(at: context.date)))
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                Spacer()
                CountdownRing(remaining: otp.secondsRemaining(at: context.date), period: otp.period, size: 30)
                Button("Remove", systemImage: "xmark") { value = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
            }
        }
    }

    private func apply(_ link: String?) {
        if let link {
            value = link
            message = nil
        } else {
            message = "No two-factor QR code found in that picture."
        }
    }
}

//
//  VaultItem+Field.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated extension VaultItem {
    enum Field {
        enum Key: String, Codable, CaseIterable, Sendable {
            case username, password, website, oneTimeCode
            case service, apiKey, clientSecret, envVariable
            case cardholder, cardNumber, cardExpiry, cvv, pin
            case fullName, email, phone, address, idNumber
            case networkName, wifiSecurity
        }

        enum Style: Sendable {
            case text
            case multiline
            case url
            case email
            case password
            case pin
            case cardNumber
            case oneTimeCode
            case envVariable

            var isSecret: Bool {
                switch self {
                case .password, .pin, .cardNumber, .oneTimeCode: true
                case .text, .multiline, .url, .email, .envVariable: false
                }
            }
        }

        struct Spec: Identifiable, Sendable {
            let key: Key
            let label: String
            let style: Style

            var id: Key { key }

            init(_ key: Key, _ label: String, _ style: Style) {
                self.key = key
                self.label = label
                self.style = style
            }
        }
    }
}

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
            case licenseKey, extraLicenseKeys, licenseType, softwareVersion, publisher
            case registeredTo, orderNumber, purchaseDate, price, seats, updatesUntil
            case bankName, accountHolder, accountNumber, iban, swift, routingNumber
            case documentType, issuingCountry, issueDate
            case organization, memberID
            case hostname, port, sshKey
        }

        enum Style: Equatable, Sendable {
            case text
            case multiline
            case secretMultiline
            case date
            case choice([String])
            case url
            case email
            case password
            case pin
            case cardNumber
            case oneTimeCode
            case envVariable

            var isSecret: Bool {
                switch self {
                case .password, .pin, .cardNumber, .oneTimeCode, .secretMultiline: true
                case .text, .multiline, .url, .email, .envVariable, .date, .choice: false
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

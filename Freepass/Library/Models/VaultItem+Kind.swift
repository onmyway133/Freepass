//
//  VaultItem+Kind.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

nonisolated extension VaultItem {
    enum Kind: String, Codable, CaseIterable, Identifiable, Sendable {
        case login
        case apiCredential
        case card
        case note
        case identity
        case wifi

        var id: Self { self }

        var title: String {
            switch self {
            case .login: "Login"
            case .apiCredential: "API Credential"
            case .card: "Credit Card"
            case .note: "Secure Note"
            case .identity: "Identity"
            case .wifi: "Wi-Fi"
            }
        }

        var pluralTitle: String {
            switch self {
            case .login: "Logins"
            case .apiCredential: "API Credentials"
            case .card: "Credit Cards"
            case .note: "Secure Notes"
            case .identity: "Identities"
            case .wifi: "Wi-Fi"
            }
        }

        var symbol: SFSymbol {
            switch self {
            case .login: .key
            case .apiCredential: .appleTerminal
            case .card: .creditcard
            case .note: .textPadHeader
            case .identity: .personTextRectangle
            case .wifi: .wifi
            }
        }

        var emoji: Emoji {
            switch self {
            case .login: .key
            case .apiCredential: .robot
            case .card: .creditCard
            case .note: .memo
            case .identity: .idCard
            case .wifi: .antenna
            }
        }

        var color: Color {
            switch self {
            case .login: .blue
            case .apiCredential: .indigo
            case .card: .orange
            case .note: .yellow
            case .identity: .green
            case .wifi: .teal
            }
        }

        var fieldSpecs: [Field.Spec] {
            switch self {
            case .login:
                [
                    .init(.username, "Username", .text),
                    .init(.password, "Password", .password),
                    .init(.website, "Website", .url),
                    .init(.oneTimeCode, "Verification Code", .oneTimeCode),
                ]
            case .apiCredential:
                [
                    .init(.service, "Service", .text),
                    .init(.apiKey, "API Key", .password),
                    .init(.clientSecret, "Secret", .password),
                    .init(.envVariable, "Environment Variable", .envVariable),
                    .init(.website, "Website", .url),
                ]
            case .card:
                [
                    .init(.cardholder, "Cardholder", .text),
                    .init(.cardNumber, "Card Number", .cardNumber),
                    .init(.cardExpiry, "Expiry (MM/YY)", .text),
                    .init(.cvv, "Security Code", .pin),
                    .init(.pin, "PIN", .pin),
                ]
            case .note:
                []
            case .identity:
                [
                    .init(.fullName, "Full Name", .text),
                    .init(.email, "Email", .email),
                    .init(.phone, "Phone", .text),
                    .init(.address, "Address", .multiline),
                    .init(.idNumber, "ID Number", .password),
                ]
            case .wifi:
                [
                    .init(.networkName, "Network Name", .text),
                    .init(.password, "Password", .password),
                    .init(.wifiSecurity, "Security", .text),
                ]
            }
        }

        var primarySecretKey: Field.Key? {
            switch self {
            case .login, .wifi: .password
            case .apiCredential: .apiKey
            case .card: .cardNumber
            case .note, .identity: nil
            }
        }
    }
}

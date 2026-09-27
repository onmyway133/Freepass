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
        case license
        case bankAccount
        case note
        case identity
        case document
        case membership
        case server
        case wifi

        var id: Self { self }

        var title: String {
            switch self {
            case .login: "Login"
            case .apiCredential: "API Credential"
            case .card: "Credit Card"
            case .note: "Secure Note"
            case .identity: "Identity"
            case .license: "Software License"
            case .bankAccount: "Bank Account"
            case .document: "Document"
            case .membership: "Membership"
            case .server: "Server"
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
            case .license: "Licenses"
            case .bankAccount: "Bank Accounts"
            case .document: "Documents"
            case .membership: "Memberships"
            case .server: "Servers"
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
            case .license: .shippingbox
            case .bankAccount: .buildingColumns
            case .document: .personTextRectangleFill
            case .membership: .ticket
            case .server: .serverRack
            case .wifi: .wifi
            }
        }

        var color: Color {
            switch self {
            case .login: .blue
            case .apiCredential: .indigo
            case .card: .orange
            case .note: .yellow
            case .identity: .green
            case .license: .purple
            case .bankAccount: .mint
            case .document: .red
            case .membership: .pink
            case .server: .gray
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
            case .license:
                [
                    .init(.licenseKey, "License Key", .password),
                    .init(.extraLicenseKeys, "More Keys", .secretMultiline),
                    .init(.licenseType, "License Type", .choice(["Lifetime", "Subscription", "Trial", "Volume", "No Key"])),
                    .init(.softwareVersion, "Version", .text),
                    .init(.publisher, "Publisher", .text),
                    .init(.registeredTo, "Registered To", .text),
                    .init(.email, "Registered Email", .email),
                    .init(.orderNumber, "Order Number", .text),
                    .init(.purchaseDate, "Purchase Date", .date),
                    .init(.price, "Price", .text),
                    .init(.seats, "Seats / Activations", .text),
                    .init(.updatesUntil, "Updates Until", .date),
                    .init(.website, "Download or Store Page", .url),
                ]
            case .bankAccount:
                [
                    .init(.bankName, "Bank", .text),
                    .init(.accountHolder, "Account Holder", .text),
                    .init(.accountNumber, "Account Number", .password),
                    .init(.iban, "IBAN", .password),
                    .init(.swift, "SWIFT / BIC", .text),
                    .init(.routingNumber, "Routing Number", .text),
                    .init(.pin, "PIN", .pin),
                    .init(.website, "Online Banking", .url),
                ]
            case .document:
                [
                    .init(.documentType, "Type", .choice(["Passport", "National ID", "Driver's License", "Residence Permit", "Insurance Card", "Other"])),
                    .init(.idNumber, "Number", .password),
                    .init(.issueDate, "Issue Date", .date),
                    .init(.fullName, "Full Name", .text),
                    .init(.issuingCountry, "Issuing Country", .text),
                ]
            case .membership:
                [
                    .init(.organization, "Organization", .text),
                    .init(.fullName, "Member Name", .text),
                    .init(.memberID, "Member ID", .text),
                    .init(.phone, "Phone", .text),
                    .init(.website, "Website", .url),
                ]
            case .server:
                [
                    .init(.hostname, "Host", .text),
                    .init(.port, "Port", .text),
                    .init(.username, "Username", .text),
                    .init(.password, "Password", .password),
                    .init(.sshKey, "Private Key", .secretMultiline),
                ]
            case .wifi:
                [
                    .init(.networkName, "Network Name", .text),
                    .init(.password, "Password", .password),
                    .init(.wifiSecurity, "Security", .text),
                ]
            }
        }

        func sectionTitle(for key: Field.Key) -> String? {
            switch self {
            case .login:
                key == .website ? "Website" : "Sign In"
            case .apiCredential:
                [.service, .website].contains(key) ? "Service" : "Credential"
            case .card:
                [.cvv, .pin].contains(key) ? "Security" : "Card"
            case .license:
                switch key {
                case .licenseKey, .extraLicenseKeys, .licenseType: "License"
                case .softwareVersion, .publisher, .website: "Product"
                case .registeredTo, .email: "Registration"
                default: "Purchase"
                }
            case .bankAccount:
                [.pin, .website].contains(key) ? "Access" : "Account"
            case .document:
                [.documentType, .idNumber, .issueDate].contains(key) ? "Document" : "Holder"
            case .membership:
                [.phone, .website].contains(key) ? "Contact" : "Membership"
            case .server:
                [.hostname, .port].contains(key) ? "Connection" : "Sign In"
            case .identity:
                [.email, .phone, .address].contains(key) ? "Contact" : "Personal"
            case .note, .wifi:
                nil
            }
        }

        var fieldSections: [(title: String?, specs: [Field.Spec])] {
            var sections: [(title: String?, specs: [Field.Spec])] = []
            for spec in fieldSpecs {
                let title = sectionTitle(for: spec.key)
                if let index = sections.firstIndex(where: { $0.title == title }) {
                    sections[index].specs.append(spec)
                } else {
                    sections.append((title, [spec]))
                }
            }
            return sections
        }

        var primarySecretKey: Field.Key? {
            switch self {
            case .login, .wifi, .server: .password
            case .apiCredential: .apiKey
            case .card: .cardNumber
            case .license: .licenseKey
            case .bankAccount: .accountNumber
            case .document: .idNumber
            case .membership: .memberID
            case .note, .identity: nil
            }
        }
    }
}

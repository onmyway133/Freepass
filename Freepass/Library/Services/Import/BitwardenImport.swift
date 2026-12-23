//
//  BitwardenImport.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum BitwardenImport {
    static func read(_ data: Data) throws -> ImportBatch {
        let root = try JSONValue(data: data)
        guard !root["encrypted"].bool else { throw VaultImporter.Failure.encrypted }
        guard root["items"].object == nil, !root["items"].array.isEmpty else {
            throw root.object?["items"] == nil ? VaultImporter.Failure.unknownFormat : .empty
        }

        var batch = ImportBatch(source: "Bitwarden")
        var folderNames: [String: String] = [:]
        for group in root["folders"].array + root["collections"].array {
            folderNames[group["id"].string] = group["name"].string
        }
        for entry in root["items"].array {
            var item = read(entry)
            let groups = [entry["folderId"].string] + entry["collectionIds"].array.map(\.string)
            item.folderID = groups.compactMap { folderNames[$0] }.first.flatMap { batch.folderID(named: $0) }
            batch.skippedPasskeys += entry["login"]["fido2Credentials"].array.count
            batch.items.append(item)
        }
        return batch
    }

    private static func read(_ entry: JSONValue) -> VaultItem {
        var item = VaultItem(kind: .note, title: entry["name"].string)
        switch entry["type"].number {
        case 1: readLogin(entry["login"], into: &item)
        case 3: readCard(entry["card"], into: &item)
        case 4: readIdentity(entry["identity"], into: &item)
        case 5: readSSHKey(entry["sshKey"], into: &item)
        case 6: readBankAccount(entry["bankAccount"], into: &item)
        case 7: readDocument(entry["driversLicense"], type: "Driver's License", into: &item)
        case 8: readDocument(entry["passport"], type: "Passport", into: &item)
        default: break
        }

        item.notes = entry["notes"].string
        item.isFavorite = entry["favorite"].bool
        if !entry["archivedDate"].string.isEmpty { item.tags = ["Archived"] }
        for field in entry["fields"].array {
            item.importValue(field["value"].string, for: nil, label: field["name"].string,
                             isSecret: field["type"].number == 1)
        }
        if let created = date(entry["creationDate"].string) { item.createdAt = created }
        if let revised = date(entry["revisionDate"].string) { item.updatedAt = revised }
        item.fillExpiryFromFields()
        item.fillMissingTitle()
        return item
    }

    private static func readLogin(_ login: JSONValue, into item: inout VaultItem) {
        item.kind = .login
        item.importValue(login["username"].string, for: .username, label: "Username", isSecret: false)
        item.importValue(login["password"].string, for: .password, label: "Password", isSecret: true)
        item.importValue(login["totp"].string, for: .oneTimeCode, label: "Verification Code", isSecret: true)
        item.importWebsites(login["uris"].array.map { $0["uri"].string })
    }

    private static func readCard(_ card: JSONValue, into item: inout VaultItem) {
        item.kind = .card
        item.importValue(card["cardholderName"].string, for: .cardholder, label: "Cardholder", isSecret: false)
        item.importValue(card["number"].string, for: .cardNumber, label: "Card Number", isSecret: true)
        item.importValue(card["code"].string, for: .cvv, label: "Security Code", isSecret: true)
        item.importValue(card["brand"].string, for: nil, label: "Brand", isSecret: false)
        let month = card["expMonth"].string
        let year = card["expYear"].string
        guard !(month + year).isEmpty else { return }
        let paddedMonth = month.count == 1 ? "0\(month)" : month
        item.importValue("\(paddedMonth)/\(year)", for: .cardExpiry, label: "Expiry", isSecret: false)
    }

    private static func readIdentity(_ identity: JSONValue, into item: inout VaultItem) {
        item.kind = .identity
        func joined(_ keys: [String], by separator: String) -> String {
            keys.map { identity[$0].string }.filter { !$0.isEmpty }.joined(separator: separator)
        }
        item[.fullName] = joined(["title", "firstName", "middleName", "lastName"], by: " ")
        item[.address] = joined(
            ["address1", "address2", "address3", "city", "state", "postalCode", "country"], by: "\n"
        )
        item[.email] = identity["email"].string
        item[.phone] = identity["phone"].string
        for (key, label, isSecret) in [
            ("ssn", "Social Security Number", true), ("passportNumber", "Passport Number", true),
            ("licenseNumber", "License Number", true), ("username", "Username", false), ("company", "Company", false),
        ] {
            item.importValue(identity[key].string, for: key == "ssn" ? .idNumber : nil, label: label, isSecret: isSecret)
        }
    }

    private static func readSSHKey(_ key: JSONValue, into item: inout VaultItem) {
        item.kind = .server
        item[.sshKey] = key["privateKey"].string
        item.importValue(key["publicKey"].string, for: nil, label: "Public Key", isSecret: false)
        item.importValue(key["keyFingerprint"].string, for: nil, label: "Fingerprint", isSecret: false)
    }

    private static func readBankAccount(_ account: JSONValue, into item: inout VaultItem) {
        item.kind = .bankAccount
        item[.bankName] = account["bankName"].string
        item[.accountHolder] = account["nameOnAccount"].string
        item[.accountNumber] = account["accountNumber"].string
        item[.routingNumber] = account["routingNumber"].string
        item[.swift] = account["swiftCode"].string
        item[.iban] = account["iban"].string
        item[.pin] = account["pin"].string
        for (key, label) in [
            ("accountType", "Account Type"), ("branchNumber", "Branch Number"), ("bankContactPhone", "Bank Phone"),
        ] {
            item.importValue(account[key].string, for: nil, label: label, isSecret: false)
        }
    }

    private static func readDocument(_ document: JSONValue, type: String, into item: inout VaultItem) {
        item.kind = .document
        item[.documentType] = type
        item[.fullName] = ["firstName", "givenName", "middleName", "lastName", "surname"]
            .map { document[$0].string }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        item[.idNumber] = document["licenseNumber"].string + document["passportNumber"].string
        item[.issuingCountry] = document["issuingCountry"].string
        let issued = document["issueDate"].string
        let isDay = VaultItem.fieldDateFormatter().date(from: issued) != nil
        item.importValue(issued, for: isDay ? .issueDate : nil, label: "Issue Date", isSecret: false)
        let expires = document["expirationDate"].string
        if !item.importExpiry(day: expires) {
            item.importValue(expires, for: nil, label: "Expires", isSecret: false)
        }
        for (key, label, isSecret) in [
            ("dateOfBirth", "Date of Birth", false), ("birthPlace", "Place of Birth", false), ("sex", "Sex", false),
            ("nationality", "Nationality", false), ("passportType", "Passport Type", false),
            ("nationalIdentificationNumber", "National ID Number", true), ("issuingState", "Issuing State", false),
            ("issuingAuthority", "Issuing Authority", false), ("licenseClass", "License Class", false),
        ] {
            item.importValue(document[key].string, for: nil, label: label, isSecret: isSecret)
        }
    }

    private static func date(_ text: String) -> Date? {
        (try? Date(text, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true)))
            ?? (try? Date(text, strategy: .iso8601))
    }
}

//
//  OnePasswordImport.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum OnePasswordImport {
    static func read(_ data: Data) throws -> ImportBatch {
        let vaults = try JSONValue(data: data)["accounts"].array.flatMap { $0["vaults"].array }
        var batch = ImportBatch(source: "1Password")
        for vault in vaults {
            let folderID = vaults.count > 1 ? batch.folderID(named: vault["attrs"]["name"].string) : nil
            for entry in vault["items"].array {
                var item = read(entry, batch: &batch)
                item.folderID = folderID
                batch.items.append(item)
            }
        }
        return batch
    }

    private static func read(_ entry: JSONValue, batch: inout ImportBatch) -> VaultItem {
        let details = entry["details"]
        let overview = entry["overview"]
        let category = Category(code: entry["categoryUuid"].string)

        var item = VaultItem(kind: category.kind, title: overview["title"].string)
        item.notes = details["notesPlain"].string
        item.tags = overview["tags"].array.map(\.string)
        item.isFavorite = (entry["favIndex"].number ?? 0) != 0
        if entry["state"].string == "archived" { item.tags.append("Archived") }
        if let created = entry["createdAt"].number { item.createdAt = Date(timeIntervalSince1970: created) }
        if let updated = entry["updatedAt"].number { item.updatedAt = Date(timeIntervalSince1970: updated) }
        if let type = category.documentType { item[.documentType] = type }

        readLogin(details, into: &item)
        let fields = details["sections"].array.flatMap { section in
            section["fields"].array.map { (section["title"].string, $0) }
        }
        if category.kind == .identity {
            let names = ["firstname", "initial", "lastname"].compactMap { id in
                fields.first { $0.1["id"].string == id }?.1["value"]["string"].string
            }
            item[.fullName] = names.filter { !$0.isEmpty }.joined(separator: " ")
        }
        for (section, field) in fields {
            read(field, section: section, category: category, into: &item, batch: &batch)
        }
        if !details["documentAttributes"]["documentId"].string.isEmpty { batch.skippedAttachments += 1 }

        item.importWebsites([overview["url"].string] + overview["urls"].array.map { $0["url"].string })
        item.fillExpiryFromFields()
        item.fillMissingTitle()
        return item
    }

    private static func readLogin(_ details: JSONValue, into item: inout VaultItem) {
        for field in details["loginFields"].array {
            guard field["fieldType"].string != "C" else { continue }
            let value = field["value"].string
            switch field["designation"].string {
            case "username":
                item.importValue(value, for: .username, label: "Username", isSecret: false)
            case "password":
                item.importValue(value, for: .password, label: "Password", isSecret: true)
            default:
                let name = field["name"].string
                item.importValue(value, for: nil, label: name.isEmpty ? field["id"].string : name,
                                 isSecret: field["fieldType"].string == "P")
            }
        }
        item.importValue(details["password"].string, for: .password, label: "Password", isSecret: true)
    }

    private static func read(
        _ field: JSONValue,
        section: String,
        category: Category,
        into item: inout VaultItem,
        batch: inout ImportBatch
    ) {
        guard let (type, value) = field["value"].object?.first else { return }
        let id = field["id"].string
        if type == "file" {
            batch.skippedAttachments += 1
            return
        }
        if category.kind == .identity, ["firstname", "initial", "lastname"].contains(id) { return }

        let text = text(of: value, type: type)
        if ["expiry_date", "expires"].contains(id) {
            if type == "monthYear", item.expiresAt == nil, let date = VaultItem.cardExpiryDate(text) {
                item.expiresAt = date
                return
            }
            if item.importExpiry(day: text) { return }
        }

        let title = field["title"].string
        let key = id.hasPrefix("TOTP_") || type == "totp" ? .oneTimeCode : category.fields[id]
        item.importValue(
            text, for: key, label: title.isEmpty ? section : title,
            isSecret: ["concealed", "totp", "creditCardNumber", "sshKey"].contains(type)
        )
    }

    private static func text(of value: JSONValue, type: String) -> String {
        switch type {
        case "date":
            guard let seconds = value.number else { return "" }
            return Date(timeIntervalSince1970: seconds).formatted(.iso8601.year().month().day())
        case "monthYear":
            guard let number = value.number.map({ Int($0) }), number > 0 else { return "" }
            return String(format: "%02d/%d", number % 100, number / 100)
        case "email":
            return value.object == nil ? value.string : value["email_address"].string
        case "address":
            return ["street", "city", "state", "zip", "country"]
                .map { value[$0].string }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
        case "sshKey":
            let key = value["metadata"]["privateKey"].string
            return key.isEmpty ? value["privateKey"].string : key
        default:
            return value.string
        }
    }

    private struct Category {
        var kind: VaultItem.Kind
        var documentType: String?
        var fields: [String: VaultItem.Field.Key] = [:]

        init(code: String) {
            switch code {
            case "001", "005", "111":
                kind = .login
                fields = ["username": .username, "password": .password]
            case "002":
                kind = .card
                fields = [
                    "cardholder": .cardholder, "ccnum": .cardNumber, "expiry": .cardExpiry,
                    "cvv": .cvv, "pin": .pin,
                ]
            case "004":
                kind = .identity
                fields = ["email": .email, "defphone": .phone, "address": .address]
            case "100":
                kind = .license
                fields = [
                    "reg_code": .licenseKey, "product_version": .softwareVersion, "reg_name": .registeredTo,
                    "reg_email": .email, "publisher_name": .publisher, "download_link": .website,
                    "retail_price": .price, "order_date": .purchaseDate, "order_number": .orderNumber,
                ]
            case "101":
                kind = .bankAccount
                fields = [
                    "bankName": .bankName, "owner": .accountHolder, "accountNo": .accountNumber,
                    "routingNo": .routingNumber, "swift": .swift, "iban": .iban, "telephonePin": .pin,
                ]
            case "103", "104", "106":
                kind = .document
                documentType = ["103": "Driver's License", "106": "Passport"][code] ?? "Other"
                fields = [
                    "number": .idNumber, "fullname": .fullName, "name": .fullName, "country": .issuingCountry,
                    "issuing_country": .issuingCountry, "issue_date": .issueDate,
                ]
            case "105", "107":
                kind = .membership
                fields = [
                    "org_name": .organization, "company_name": .organization, "member_name": .fullName,
                    "membership_no": .memberID, "phone": .phone, "website": .website,
                ]
            case "108":
                kind = .identity
                fields = ["name": .fullName, "number": .idNumber]
            case "109":
                kind = .wifi
                fields = [
                    "network_name": .networkName, "wireless_password": .password,
                    "wireless_security": .wifiSecurity,
                ]
            case "102", "110", "114":
                kind = .server
                fields = [
                    "url": .hostname, "hostname": .hostname, "port": .port, "username": .username,
                    "password": .password, "private_key": .sshKey,
                ]
            case "112":
                kind = .apiCredential
                fields = ["credential": .apiKey, "hostname": .website]
            default:
                kind = .note
            }
        }
    }
}

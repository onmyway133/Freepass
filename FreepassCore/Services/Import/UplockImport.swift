//
//  UplockImport.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum UplockImport {
    private struct Entry {
        var title: String
        var type: String
        var note: String
        var folder: String
        var isArchived = false
        var createdAt: Date?
        var updatedAt: Date?
        var fields: [Field]
    }

    private struct Field {
        var title: String
        var type: String
        var value: String
        var isSecret: Bool
        var isDate = false
        var isGuarded = false
    }

    private static let csvColumns = ["label", "type", "note", "fields", "folder"]

    static func dataPath(in names: [String]) -> String? {
        names.first { name in
            let parts = name.split(separator: "/")
            return parts.count == 2 && parts[1] == "data.json"
        }
    }

    static func isCSV(_ headers: [String]) -> Bool {
        Set(csvColumns).isSubset(of: headers)
    }

    static func read(_ data: Data) throws -> ImportBatch {
        let entries = try JSONValue(data: data).array
        guard entries.allSatisfy({ $0.object?["label"] != nil && $0.object?["fields"] != nil }) else {
            throw VaultImporter.Failure.unknownFormat
        }
        var batch = ImportBatch(source: "Uplock")
        for json in entries {
            add(Entry(
                title: json["label"].string,
                type: json["type"].string,
                note: json["note"].string,
                folder: json["folder"]["title"].string,
                isArchived: json["isArchived"].bool,
                createdAt: json["creationDate"].number.map(Date.init(timeIntervalSinceReferenceDate:)),
                updatedAt: json["modifiedDate"].number.map(Date.init(timeIntervalSinceReferenceDate:)),
                fields: json["fields"].array.map(field)
            ), to: &batch)
            batch.skippedAttachments += json["attachments"].array.count
        }
        return batch
    }

    static func read(rows: [[String]], headers: [String]) -> ImportBatch {
        var batch = ImportBatch(source: "Uplock")
        for row in rows where row.contains(where: { !$0.isEmpty }) {
            let cells = Dictionary(zip(headers, row), uniquingKeysWith: { first, _ in first })
            add(Entry(
                title: cells["label"] ?? "",
                type: cells["type"] ?? "",
                note: cells["note"] ?? "",
                folder: cells["folder"] ?? "",
                createdAt: cells["creationdate"].flatMap(timestamp),
                updatedAt: cells["modifieddate"].flatMap(timestamp),
                fields: fields(in: cells["fields"] ?? "")
            ), to: &batch)
        }
        return batch
    }

    private static func field(_ json: JSONValue) -> Field {
        var field = Field(
            title: json["title"].string,
            type: json["type"].string,
            value: json["value"].string,
            isSecret: json["guarded"].bool,
            isGuarded: json["guarded"].bool
        )
        if field.type == "custom", let type = onePasswordTypes[field.title.lowercased()] { field.type = type }
        if let seconds = json["date"].number {
            field.value = day(Date(timeIntervalSinceReferenceDate: seconds))
            field.isDate = true
        }
        return field
    }

    private static func fields(in text: String) -> [Field] {
        var fields: [Field] = []
        for line in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            if let match = line.wholeMatch(of: /\[(.*?)\]  (.*)/) {
                let title = String(match.1)
                fields.append(Field(
                    title: title,
                    type: types[title.lowercased()] ?? onePasswordTypes[title.lowercased()] ?? "custom",
                    value: String(match.2), isSecret: true
                ))
            } else if fields.isEmpty {
                fields.append(Field(title: "", type: "custom", value: String(line), isSecret: true))
            } else {
                fields[fields.count - 1].value += "\n" + line
            }
        }
        return fields.map { field in
            var field = field
            if let date = timestamp(field.value.trimmingCharacters(in: .whitespacesAndNewlines)) {
                field.value = day(date)
                field.isDate = true
            }
            return field
        }
    }

    private static func add(_ entry: Entry, to batch: inout ImportBatch) {
        let filled = entry.fields.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let kind = kind(of: entry.type, fields: Set(filled.map(\.type)))
        var item = VaultItem(kind: kind, title: entry.title)
        item.notes = entry.note
        item.folderID = batch.folderID(named: entry.folder)
        if entry.isArchived { item.tags.append("Archived") }
        if let date = entry.createdAt { item.createdAt = date }
        if let date = entry.updatedAt { item.updatedAt = date }
        if kind == .document { item[.documentType] = documentTypes[entry.type] ?? "Other" }

        for field in filled {
            let value = field.value.trimmingCharacters(in: .whitespacesAndNewlines)
            if isExpiry(field), setExpiry(value, isDate: field.isDate, on: &item) { continue }
            let keys = keys(for: field.type, in: kind).filter { !field.isGuarded || staysHidden($0, in: kind) }
            let key = keys.first { item[$0].isEmpty }
            item.importValue(value, for: key, label: field.title, isSecret: field.isSecret)
        }
        item.fillExpiryFromFields()
        item.fillMissingTitle()
        batch.items.append(item)
    }

    private static func staysHidden(_ key: VaultItem.Field.Key, in kind: VaultItem.Kind) -> Bool {
        key == .cardExpiry || kind.fieldSpecs.contains { $0.key == key && $0.style.isSecret }
    }

    private static func isExpiry(_ field: Field) -> Bool {
        switch field.type {
        case "expirationDate", "cardExpirationDate": true
        case "date": ["expires", "expiry date", "expiration", "expiration date"].contains(field.title.lowercased())
        default: false
        }
    }

    private static func setExpiry(_ value: String, isDate: Bool, on item: inout VaultItem) -> Bool {
        if isDate { return item.importExpiry(day: value) }
        guard item.kind != .card, item.expiresAt == nil,
              value.wholeMatch(of: /\d{1,2}\s*\/\s*(\d{2}|\d{4})/) != nil,
              let date = VaultItem.cardExpiryDate(value) else { return false }
        item.expiresAt = date
        return true
    }

    private static func kind(of type: String, fields: Set<String>) -> VaultItem.Kind {
        switch type {
        case "creditCard", "giftCard": .card
        case "bankAccount": .bankAccount
        case "passport", "driverLicense", "idCard", "insurance", "document", "certificate", "medical": .document
        case "identity": .identity
        case "membership", "rewards": .membership
        case "software": .license
        case "secret":
            if fields.contains("credential") {
                .apiCredential
            } else if !fields.isDisjoint(with: ["networkName", "networkPassword"]) {
                .wifi
            } else if fields.contains("password") {
                .login
            } else {
                .apiCredential
            }
        default: .note
        }
    }

    private static let documentTypes = [
        "passport": "Passport",
        "driverLicense": "Driver's License",
        "insurance": "Insurance Card",
    ]

    private static func keys(for type: String, in kind: VaultItem.Kind) -> [VaultItem.Field.Key] {
        switch (kind, type) {
        case (.card, "cardName"), (.card, "fullName"): [.cardholder]
        case (.card, "cardNumber"), (.card, "number"): [.cardNumber]
        case (.card, "cardExpirationDate"): [.cardExpiry]
        case (.card, "cvv"): [.cvv]
        case (.bankAccount, "bankName"): [.bankName]
        case (.bankAccount, "fullName"): [.accountHolder]
        case (.bankAccount, "accountNumber"): [.accountNumber]
        case (.bankAccount, "iban"): [.iban]
        case (.bankAccount, "swift"): [.swift]
        case (.bankAccount, "routingNumber"): [.routingNumber]
        case (.card, "pin"), (.bankAccount, "pin"): [.pin]
        case (.document, "number"), (.document, "membershipID"), (.identity, "number"): [.idNumber]
        case (.document, "country"): [.issuingCountry]
        case (.document, "issuedOn"): [.issueDate]
        case (.document, "patientName"): [.fullName]
        case (.membership, "organization"), (.membership, "companyName"): [.organization]
        case (.membership, "membershipID"), (.membership, "number"): [.memberID]
        case (.identity, "address"): [.address]
        case (.identity, "phone"), (.membership, "phone"): [.phone]
        case (.identity, "email"), (.license, "email"): [.email]
        case (.license, "licenseKey"): [.licenseKey, .extraLicenseKeys]
        case (.license, "version"): [.softwareVersion]
        case (.license, "companyName"), (.license, "manufacturer"): [.publisher]
        case (.license, "licensedTo"): [.registeredTo]
        case (.apiCredential, "credential"): [.apiKey]
        case (.apiCredential, "organization"), (.apiCredential, "companyName"): [.service]
        case (.wifi, "networkName"): [.networkName]
        case (.wifi, "networkPassword"): [.password]
        case (.login, "username"): [.username]
        case (.login, "password"): [.password]
        case (.document, "fullName"), (.identity, "fullName"), (.membership, "fullName"): [.fullName]
        case (_, "website"): [.website]
        default: []
        }
    }

    private static let types = [
        "name on card": "cardName",
        "card number": "cardNumber",
        "card expiration": "cardExpirationDate",
        "cvv": "cvv",
        "pin": "pin",
        "bank name": "bankName",
        "account number": "accountNumber",
        "iban": "iban",
        "swift": "swift",
        "routing number": "routingNumber",
        "number": "number",
        "full name": "fullName",
        "patient": "patientName",
        "issuing country": "country",
        "issued on": "issuedOn",
        "expiration": "expirationDate",
        "expires": "date",
        "expiry date": "date",
        "expiration date": "date",
        "organization": "organization",
        "company name": "companyName",
        "manufacturer": "manufacturer",
        "membership id": "membershipID",
        "address": "address",
        "phone number": "phone",
        "email": "email",
        "website": "website",
        "license key": "licenseKey",
        "licensed to": "licensedTo",
        "version": "version",
        "credential": "credential",
        "network name": "networkName",
        "network password": "networkPassword",
        "username": "username",
        "password": "password",
    ]

    private static let onePasswordTypes = [
        "cardholder name": "cardName",
        "verification number": "cvv",
        "name on account": "fullName",
        "member name": "fullName",
        "member id": "membershipID",
        "wireless network password": "networkPassword",
    ]

    private static func day(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day())
    }

    private static func timestamp(_ text: String) -> Date? {
        guard text.wholeMatch(of: /\d{4}-\d\d-\d\d \d\d:\d\d:\d\d GMT.*/) != nil else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss ZZZZ"
        return formatter.date(from: text)
    }
}

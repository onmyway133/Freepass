//
//  CSVImport.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum CSVImport {
    private enum Column {
        case title, url, username, password, notes, oneTimeCode, tags, favorite, archived, folder, type, fields
        case ignored

        init?(_ header: String) {
            switch header {
            case "title", "name": self = .title
            case "url", "urls", "website", "login_uri": self = .url
            case "username", "user name", "login_username": self = .username
            case "password", "login_password": self = .password
            case "notes", "note": self = .notes
            case "otpauth", "one-time password", "totp", "login_totp": self = .oneTimeCode
            case "tags": self = .tags
            case "favorite": self = .favorite
            case "archived": self = .archived
            case "folder", "collections": self = .folder
            case "type": self = .type
            case "fields": self = .fields
            case "reprompt", "": self = .ignored
            default: return nil
            }
        }
    }

    static func read(_ text: String) throws -> ImportBatch {
        var rows = rows(of: text)
        guard !rows.isEmpty else { throw VaultImporter.Failure.unknownFormat }
        let titles = rows.removeFirst().map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let headers = titles.map { $0.lowercased() }
        if UplockImport.isCSV(headers) { return UplockImport.read(rows: rows, headers: headers) }
        let columns = headers.map(Column.init)
        guard columns.contains(.password) else { throw VaultImporter.Failure.unknownFormat }

        var batch = ImportBatch(source: source(headers))
        for row in rows where row.contains(where: { !$0.isEmpty }) {
            batch.items.append(read(row, titles: titles, columns: columns, batch: &batch))
        }
        return batch
    }

    private static func source(_ headers: [String]) -> String {
        if headers.contains("login_uri") { return "Bitwarden" }
        if headers.contains("archived") { return "1Password" }
        if headers == ["title", "url", "username", "password", "notes", "otpauth"] { return "Apple Passwords" }
        return "CSV"
    }

    private static func read(
        _ row: [String],
        titles: [String],
        columns: [Column?],
        batch: inout ImportBatch
    ) -> VaultItem {
        var item = VaultItem(kind: .login)
        if let index = columns.firstIndex(of: .type), row.indices.contains(index), row[index] == "note" {
            item.kind = .note
        }
        for (index, value) in row.enumerated() where columns.indices.contains(index) && !value.isEmpty {
            switch columns[index] {
            case .title: item.title = value
            case .url: item.importWebsites(addresses(in: value))
            case .username: item.importValue(value, for: .username, label: "Username", isSecret: false)
            case .password: item.importValue(value, for: .password, label: "Password", isSecret: true)
            case .notes: item.notes = value
            case .oneTimeCode: item.importValue(value, for: .oneTimeCode, label: "Verification Code", isSecret: true)
            case .tags: item.tags += value.split(whereSeparator: { ",;".contains($0) }).map(String.init)
            case .favorite: item.isFavorite = ["1", "true"].contains(value.lowercased())
            case .archived: if ["1", "true"].contains(value.lowercased()) { item.tags.append("Archived") }
            case .folder: item.folderID = batch.folderID(named: value)
            case .fields: readFields(value, into: &item)
            case .type, .ignored: break
            case nil: item.importValue(value, for: nil, label: titles[index], isSecret: true)
            }
        }
        item.fillMissingTitle()
        return item
    }

    private static func addresses(in value: String) -> [String] {
        value.replacing(/,\s*(?=[A-Za-z][A-Za-z0-9+.\-]*:\/\/)/, with: "\n").components(separatedBy: "\n")
    }

    private static func readFields(_ text: String, into item: inout VaultItem) {
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: ": ", maxSplits: 1)
            item.importValue(String(parts.last ?? ""), for: nil,
                             label: parts.count == 2 ? String(parts[0]) : "Field", isSecret: true)
        }
    }

    static func rows(of text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var cell = ""
        var isQuoted = false
        var characters = text.drop { $0 == "\u{FEFF}" }.makeIterator()
        var pending = characters.next()
        while let character = pending {
            pending = characters.next()
            if isQuoted {
                if character != "\"" {
                    cell.append(character)
                } else if pending == "\"" {
                    cell.append("\"")
                    pending = characters.next()
                } else {
                    isQuoted = false
                }
            } else if character == "\"", cell.isEmpty {
                isQuoted = true
            } else if character == "," {
                row.append(cell)
                cell = ""
            } else if character.isNewline {
                rows.append(row + [cell])
                row = []
                cell = ""
            } else {
                cell.append(character)
            }
        }
        if !cell.isEmpty || !row.isEmpty { rows.append(row + [cell]) }
        return rows
    }
}

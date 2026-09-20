//
//  VaultItem.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct VaultItem: Identifiable, Hashable, Sendable {
    var id = UUID()
    var kind: Kind
    var title: String
    var fields: [String: String] = [:]
    var customFields: [CustomField] = []
    var notes = ""
    var folderID: UUID?
    var vaultID: UUID?
    var tags: [String] = []
    var isFavorite = false
    var expiresAt: Date?
    var allowsAgentAccess = false
    var createdAt = Date()
    var updatedAt = Date()

    init(kind: Kind, title: String = "") {
        self.kind = kind
        self.title = title
    }

    subscript(key: Field.Key) -> String {
        get { fields[key.rawValue] ?? "" }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            fields[key.rawValue] = trimmed.isEmpty ? nil : newValue
        }
    }
}

nonisolated extension VaultItem {
    struct CustomField: Identifiable, Hashable, Codable, Sendable {
        var id = UUID()
        var label: String
        var value: String
        var isSecret: Bool
    }

    enum ExpiryStatus: Equatable, Sendable {
        case none
        case valid
        case expiringSoon(days: Int)
        case expired
    }
}

nonisolated extension VaultItem {
    static let expiringSoonDays = 14

    func expiryStatus(now: Date = .now, calendar: Calendar = .current) -> ExpiryStatus {
        guard let expiresAt else { return .none }
        if expiresAt <= now { return .expired }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: expiresAt)
        ).day ?? 0
        return days <= Self.expiringSoonDays ? .expiringSoon(days: days) : .valid
    }

    var subtitle: String {
        switch kind {
        case .login: self[.username].isEmpty ? self[.website] : self[.username]
        case .card: Self.maskedCardNumber(self[.cardNumber])
        case .note: notes.split(separator: "\n").first.map(String.init) ?? ""
        case .identity: self[.fullName].isEmpty ? self[.email] : self[.fullName]
        case .wifi: self[.networkName]
        case .apiCredential: self[.envVariable].isEmpty ? self[.service] : self[.envVariable]
        }
    }

    var primarySecret: (key: Field.Key, value: String)? {
        guard let key = kind.primarySecretKey else { return nil }
        let value = self[key]
        return value.isEmpty ? nil : (key, value)
    }

    var websiteURL: URL? {
        let raw = self[.website].trimmingCharacters(in: .whitespaces)
        guard !raw.isEmpty else { return nil }
        let withScheme = raw.contains("://") ? raw : "https://\(raw)"
        guard let url = URL(string: withScheme), url.scheme == "https" || url.scheme == "http" else {
            return nil
        }
        return url
    }

    static func maskedCardNumber(_ number: String) -> String {
        let digits = number.filter(\.isNumber)
        guard digits.count >= 4 else { return "" }
        return "•••• \(digits.suffix(4))"
    }

    var searchableText: String {
        var parts = [title, notes, kind.title] + tags
        for spec in kind.fieldSpecs where !spec.style.isSecret {
            parts.append(self[spec.key])
        }
        parts += customFields.filter { !$0.isSecret }.flatMap { [$0.label, $0.value] }
        return parts.joined(separator: " ")
    }

    func matches(query: String) -> Bool {
        let terms = query.split(whereSeparator: \.isWhitespace)
        guard !terms.isEmpty else { return true }
        let text = searchableText
        return terms.allSatisfy { text.localizedStandardContains($0) }
    }
}

nonisolated extension VaultItem: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, kind, title, fields, customFields, notes, folderID, vaultID, tags, isFavorite
        case expiresAt, allowsAgentAccess, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        kind = (try? c.decode(Kind.self, forKey: .kind)) ?? .note
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        fields = try c.decodeIfPresent([String: String].self, forKey: .fields) ?? [:]
        customFields = try c.decodeIfPresent([CustomField].self, forKey: .customFields) ?? []
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        folderID = try c.decodeIfPresent(UUID.self, forKey: .folderID)
        vaultID = try c.decodeIfPresent(UUID.self, forKey: .vaultID)
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        expiresAt = try c.decodeIfPresent(Date.self, forKey: .expiresAt)
        allowsAgentAccess = try c.decodeIfPresent(Bool.self, forKey: .allowsAgentAccess) ?? false
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(kind, forKey: .kind)
        try c.encode(title, forKey: .title)
        try c.encode(fields, forKey: .fields)
        try c.encode(customFields, forKey: .customFields)
        try c.encode(notes, forKey: .notes)
        try c.encodeIfPresent(folderID, forKey: .folderID)
        try c.encodeIfPresent(vaultID, forKey: .vaultID)
        try c.encode(tags, forKey: .tags)
        try c.encode(isFavorite, forKey: .isFavorite)
        try c.encodeIfPresent(expiresAt, forKey: .expiresAt)
        try c.encode(allowsAgentAccess, forKey: .allowsAgentAccess)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(updatedAt, forKey: .updatedAt)
    }
}

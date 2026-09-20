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

    enum ExpiryBucket: String, CaseIterable, Identifiable, Sendable {
        case expired
        case soon
        case later

        var id: Self { self }

        var title: String {
            switch self {
            case .expired: "Expired"
            case .soon: "Next \(VaultItem.upcomingDays) Days"
            case .later: "Later"
            }
        }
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
    static let upcomingDays = 30

    func expiryBucket(now: Date = .now, calendar: Calendar = .current) -> ExpiryBucket? {
        guard let expiresAt else { return nil }
        if expiresAt <= now { return .expired }
        guard let limit = calendar.date(byAdding: .day, value: Self.upcomingDays, to: now) else { return .later }
        return expiresAt <= limit ? .soon : .later
    }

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
        case .license: [self[.publisher], self[.softwareVersion], self[.licenseType]].filter { !$0.isEmpty }.joined(separator: " · ")
        case .bankAccount: [self[.bankName], Self.maskedTail(self[.accountNumber])].filter { !$0.isEmpty }.joined(separator: " ")
        case .document: self[.documentType].isEmpty ? self[.fullName] : self[.documentType]
        case .membership: self[.organization].isEmpty ? self[.fullName] : self[.organization]
        case .server: self[.username].isEmpty ? self[.hostname] : "\(self[.username])@\(self[.hostname])"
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

    static func maskedTail(_ value: String) -> String {
        let chars = value.filter { $0.isLetter || $0.isNumber }
        guard chars.count >= 4 else { return "" }
        return "•••• \(chars.suffix(4))"
    }

    static func fieldDateFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    func fieldDate(_ key: Field.Key) -> Date? {
        Self.fieldDateFormatter().date(from: self[key])
    }

    mutating func setFieldDate(_ key: Field.Key, _ date: Date?) {
        self[key] = date.map { Self.fieldDateFormatter().string(from: $0) } ?? ""
    }

    static func cardExpiryDate(_ text: String, calendar: Calendar = .current) -> Date? {
        let parts = text.split { !$0.isNumber }.compactMap { Int($0) }
        guard parts.count == 2, (1...12).contains(parts[0]) else { return nil }
        let year = parts[1] < 100 ? 2000 + parts[1] : parts[1]
        guard let start = calendar.date(from: DateComponents(year: year, month: parts[0], day: 1)),
              let nextMonth = calendar.date(byAdding: .month, value: 1, to: start) else { return nil }
        return calendar.date(byAdding: .second, value: -1, to: nextMonth)
    }

    mutating func fillExpiryFromFields(calendar: Calendar = .current) {
        guard expiresAt == nil, kind == .card else { return }
        expiresAt = Self.cardExpiryDate(self[.cardExpiry], calendar: calendar)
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

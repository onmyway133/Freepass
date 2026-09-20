//
//  ReminderService.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation
import UserNotifications

@Observable
final class ReminderService: NSObject {
    static let shared = ReminderService()

    var pendingItemID: VaultItem.ID?

    nonisolated struct Plan: Equatable, Sendable {
        var id: String
        var itemID: UUID
        var title: String
        var body: String
        var fireDate: DateComponents
    }

    nonisolated static let maxPending = 60
    nonisolated static let hour = 9
    nonisolated static let idPrefix = "expiry."

    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func reschedule(_ items: [VaultItem]) {
        let settings = Settings.shared
        let plans = settings.remindsBeforeExpiry
            ? Self.plans(for: items, leadDays: settings.reminderLeadDays)
            : []
        Task { await apply(plans) }
    }

    private func apply(_ plans: [Plan]) async {
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(Self.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        guard !plans.isEmpty else { return }
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return }
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default
            content.userInfo = ["itemID": plan.itemID.uuidString]
            let trigger = UNCalendarNotificationTrigger(dateMatching: plan.fireDate, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
        }
    }

    nonisolated static func plans(
        for items: [VaultItem], leadDays: Int, now: Date = .now, calendar: Calendar = .current
    ) -> [Plan] {
        var plans: [(date: Date, plan: Plan)] = []
        for item in items {
            guard let expiresAt = item.expiresAt, expiresAt > now else { continue }
            let name = item.title.isEmpty ? item.kind.title : item.title
            let expiryDay = calendar.startOfDay(for: expiresAt)

            if leadDays > 0,
               let leadDay = calendar.date(byAdding: .day, value: -leadDays, to: expiryDay),
               let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: leadDay),
               fire > now {
                plans.append((fire, Plan(
                    id: "\(idPrefix)\(item.id.uuidString).before",
                    itemID: item.id,
                    title: "\(name) expires in \(leadDays) day\(leadDays == 1 ? "" : "s")",
                    body: "\(item.kind.title) · \(expiresAt.formatted(date: .long, time: .omitted)). Renew it in time.",
                    fireDate: components(fire, calendar)
                )))
            }
            if let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: expiryDay),
               fire > now, fire < expiresAt {
                plans.append((fire, Plan(
                    id: "\(idPrefix)\(item.id.uuidString).day",
                    itemID: item.id,
                    title: "\(name) expires today",
                    body: "\(item.kind.title). Open Freepass to update it.",
                    fireDate: components(fire, calendar)
                )))
            }
        }
        return plans
            .sorted { $0.date < $1.date }
            .prefix(maxPending)
            .map(\.plan)
    }

    private nonisolated static func components(_ date: Date, _ calendar: Calendar) -> DateComponents {
        calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
    }
}

extension ReminderService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard let raw = response.notification.request.content.userInfo["itemID"] as? String,
              let id = UUID(uuidString: raw) else { return }
        await MainActor.run {
            ReminderService.shared.pendingItemID = id
        }
    }
}

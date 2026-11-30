import Foundation
import SwiftData
import UserNotifications

@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private var refreshTask: Task<Int, Error>?
    private init() {}

    func requestAuthorization() async -> Bool {
        do { return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) }
        catch { return false }
    }

    func scheduleExpirationNotifications(for item: EmergencyItem) async {
        guard let context = item.modelContext else { return }
        do { _ = try await refresh(context: context) }
        catch { UserDefaults.standard.set(true, forKey: "notificationSchedulingFailed") }
    }

    /// Keep a bounded, chronological queue. Rebuilt on foreground, mutations and language changes.
    @discardableResult
    func refresh(context: ModelContext) async throws -> Int {
        let items = try context.fetch(FetchDescriptor<EmergencyItem>())
        let isEnglish = UserDefaults.standard.string(forKey: "appLanguage") == "en"
        let requests = items.flatMap { self.requests(for: $0, english: isEnglish) }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date < rhs.date }
                return lhs.request.identifier < rhs.request.identifier
            }
        let previous = refreshTask
        let task = Task<Int, Error> {
            _ = try? await previous?.value
            return try await self.install(requests.map(\.request))
        }
        refreshTask = task
        return try await task.value
    }

    private func install(_ requests: [UNNotificationRequest]) async throws -> Int {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.identifier.hasPrefix("expiration-") }.map(\.identifier))
        let authorization = await center.notificationSettings()
        guard authorization.authorizationStatus == .authorized || authorization.authorizationStatus == .provisional else { return 0 }
        let otherCount = pending.filter { !$0.identifier.hasPrefix("expiration-") }.count
        let budget = max(0, 60 - otherCount)
        var count = 0
        for request in requests.prefix(budget) {
            try await center.add(request)
            count += 1
        }
        UserDefaults.standard.set(false, forKey: "notificationSchedulingFailed")
        return count
    }

    func removeNotifications(for item: EmergencyItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers(for: item))
    }

    private func identifiers(for item: EmergencyItem) -> [String] {
        [180, 90, 30, 7].map { "expiration-\(item.id.uuidString)-\($0)" }
    }
    private func requests(for item: EmergencyItem, english: Bool) -> [(date: Date, request: UNNotificationRequest)] {
        guard item.quantity > 0, let expiration = item.expirationDate else { return [] }
        return [180, 90, 30, 7].compactMap { days in
            guard let raw = Calendar.current.date(byAdding: .day, value: -days, to: expiration) else { return nil }
            var parts = Calendar.current.dateComponents([.year, .month, .day], from: raw)
            parts.hour = 9; parts.minute = 0
            guard let date = Calendar.current.date(from: parts), date > .now else { return nil }
            let content = UNMutableNotificationContent()
            content.title = english ? "ReadyKit • Item expiration" : "ReadyKit • Λήξη προϊόντος"
            content.body = english ? "\(item.name) expires in \(days) days. Check it and plan a replacement." : "Το \(item.name) λήγει σε \(days) ημέρες. Έλεγξέ το και προγραμμάτισε αντικατάσταση."
            content.sound = .default
            let request = UNNotificationRequest(identifier: "expiration-\(item.id.uuidString)-\(days)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            return (date, request)
        }
    }
}

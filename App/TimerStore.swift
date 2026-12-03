import CountdownCore
import Foundation
import SwiftUI
import UserNotifications
import WidgetKit

@MainActor
final class TimerStore: ObservableObject {
    @Published private(set) var timers: [CountdownTimer] = []
    @Published private(set) var hoursAt72: Bool = false
    @Published var notificationDestination: UUID?

    private let defaults: UserDefaults?
    private let cloud: NSUbiquitousKeyValueStore?
    private let notifications: UNUserNotificationCenter
    private var timestamp = Date.distantPast
    private var recurrenceMonitor: Task<Void, Never>?
    private var active = false
    private var cloudObserver: NSObjectProtocol?
    private let notificationDelegate = NotificationDelegate()
    private var pendingNotifications: [UUID: CountdownTimer] = [:]
    private var notificationWorker: Task<Void, Never>?

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        if testing {
            defaults = UserDefaults(suiteName: "CountdownTimers.UITests")
            cloud = nil
            if ProcessInfo.processInfo.arguments.contains("--reset-data") {
                defaults?.removePersistentDomain(forName: "CountdownTimers.UITests")
                if ProcessInfo.processInfo.arguments.contains("--seed-expired") {
                    let sample = CountdownTimer(name: "Birthday", targetDate: .distantPast, emoji: "🎂")
                    defaults?.set(try? JSONEncoder().encode([sample]), forKey: TimerData.timersKey)
                }
            }
        } else {
            let current = UserDefaults(suiteName: TimerData.appGroupID)
            if let current {
                TimerData.migrate(from: UserDefaults(suiteName: TimerData.previousAppGroupID), to: current)
            }
            defaults = current
            cloud = .default
        }
        notifications = .current()
        timers = TimerData.readTimers(from: defaults)
        hoursAt72 = TimerData.hoursPolicy(from: defaults)
        timestamp = defaults?.object(forKey: TimerData.timestampKey) as? Date ?? .distantPast
        notificationDelegate.onCompletion = { [weak self] id in
            self?.notificationDestination = id
        }
        if !testing { notifications.delegate = notificationDelegate }
        if let cloud {
            cloudObserver = NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                object: cloud, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.checkCloud()
                    self?.updateRecurrences()
                }
            }
            cloud.synchronize()
            checkCloud()
        }
    }

    deinit {
        if let cloudObserver { NotificationCenter.default.removeObserver(cloudObserver) }
        recurrenceMonitor?.cancel()
        notificationWorker?.cancel()
    }

    func setActive(_ value: Bool) {
        active = value
        if value {
            cloud?.synchronize()
            checkCloud()
            updateRecurrences()
        } else {
            recurrenceMonitor?.cancel()
        }
    }

    func setHoursPolicy(_ value: Bool) {
        hoursAt72 = value
        TimerData.saveHoursPolicy(value, to: defaults, reload: reloadWidgets)
    }

    func save(_ timer: CountdownTimer) {
        var list = TimerList(timers)
        list.save(timer, at: .now)
        saveTimers(list.timers)
        if let saved = timers.first(where: { $0.id == timer.id }) {
            enqueueNotifications([saved])
        }
        scheduleMonitor()
    }

    func remove(_ offsets: IndexSet) {
        var updated = timers
        updated.remove(atOffsets: offsets)
        adoptLocalEdit(updated)
    }

    func move(_ offsets: IndexSet, to destination: Int) {
        var updated = timers
        updated.move(fromOffsets: offsets, toOffset: destination)
        saveTimers(updated)
    }

    private func adoptLocalEdit(_ updated: [CountdownTimer]) {
        let removed = Set(timers.map(\.id)).subtracting(updated.map(\.id))
        cancelNotifications(removed)
        saveTimers(updated)
        scheduleMonitor()
    }

    private func cache(_ list: [CountdownTimer], date: Date) {
        timers = list
        timestamp = date
        defaults?.set(try? JSONEncoder().encode(list), forKey: TimerData.timersKey)
        defaults?.set(date, forKey: TimerData.timestampKey)
    }

    private func persist(_ list: [CountdownTimer]) {
        let date = max(Date.now, timestamp.addingTimeInterval(0.000001))
        cache(list, date: date)
        mirrorToCloud()
    }

    private func saveTimers(_ list: [CountdownTimer]) {
        persist(list)
        reloadWidgets()
    }

    private func mirrorToCloud() {
        guard let cloud,
              let bytes = try? JSONEncoder().encode(TimerData.Payload(timers: timers, lastModified: timestamp))
        else { return }
        cloud.set(bytes, forKey: TimerData.cloudKey)
        cloud.synchronize()
    }

    private func checkCloud() {
        guard let cloud else { return }
        guard let bytes = cloud.data(forKey: TimerData.cloudKey) else {
            // Preserve the cached list while iCloud is initializing.
            mirrorToCloud()
            return
        }
        guard let remote = try? JSONDecoder().decode(TimerData.Payload.self, from: bytes),
              remote.isNewer(than: timestamp) else { return }
        let previous = Dictionary(timers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        cancelNotifications(Set(previous.keys).subtracting(remote.timers.map(\.id)))
        cache(remote.timers, date: remote.lastModified)
        enqueueNotifications(remote.timers.filter { previous[$0.id] != $0 }, requestPermission: false)
        reloadWidgets()
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func updateRecurrences() {
        var list = TimerList(timers)
        list.advanceExpiredRecurringTimers(at: .now, persist: persist,
                                           reschedule: { enqueueNotifications($0, requestPermission: false) },
                                           reload: reloadWidgets)
        scheduleMonitor()
    }

    private func scheduleMonitor() {
        recurrenceMonitor?.cancel()
        guard active, let deadline = TimerList(timers).nextRecurrenceDeadline else { return }
        let delay = max(0.05, deadline.timeIntervalSinceNow)
        recurrenceMonitor = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(min(delay, 86_400)))
                self?.updateRecurrences()
            } catch is CancellationError {
                return
            } catch {}
        }
    }

    private func cancelNotifications(_ ids: Set<UUID>) {
        for id in ids { pendingNotifications.removeValue(forKey: id) }
        notifications.removePendingNotificationRequests(withIdentifiers: ids.map(\.uuidString))
    }

    private func enqueueNotifications(_ changed: [CountdownTimer], requestPermission: Bool = true) {
        guard !ProcessInfo.processInfo.arguments.contains("--ui-testing"), !changed.isEmpty else { return }
        for timer in changed { pendingNotifications[timer.id] = timer }
        guard notificationWorker == nil else { return }
        notificationWorker = Task { [weak self] in
            guard let self else { return }
            if requestPermission {
                _ = try? await notifications.requestAuthorization(options: [.alert, .sound])
            }
            while let timer = pendingNotifications.values.first {
                pendingNotifications.removeValue(forKey: timer.id)
                let identifier = timer.id.uuidString
                notifications.removePendingNotificationRequests(withIdentifiers: [identifier])
                guard timers.contains(timer) else { continue }
                let trigger: UNNotificationTrigger
                if timer.recurrence == .none {
                    let interval = timer.targetDate.timeIntervalSinceNow
                    guard interval > 0 else { continue }
                    trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                } else {
                    trigger = UNCalendarNotificationTrigger(
                        dateMatching: timer.recurrence.notificationComponents(for: timer.targetDate), repeats: true)
                }
                let content = UNMutableNotificationContent()
                content.title = timer.name
                content.body = "It's time!"
                content.sound = .default
                content.userInfo = ["oneShot": timer.recurrence == .none]
                try? await notifications.add(UNNotificationRequest(identifier: identifier,
                                                                     content: content, trigger: trigger))
                if !timers.contains(timer) {
                    notifications.removePendingNotificationRequests(withIdentifiers: [identifier])
                }
            }
            notificationWorker = nil
        }
    }
}

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    @MainActor var onCompletion: ((UUID) -> Void)?

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await route(notification)
        return [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        await route(response.notification)
    }

    @MainActor private func route(_ notification: UNNotification) {
        let request = notification.request
        guard request.content.userInfo["oneShot"] as? Bool ?? !(request.trigger?.repeats ?? false),
              let id = UUID(uuidString: request.identifier) else { return }
        onCompletion?(id)
    }
}

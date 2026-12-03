import Foundation

public enum TimerData {
    public static let appGroupID = "group.com.net-par.countdowntimers"
    public static let previousAppGroupID = "group.com.theswensons.countdowntimers"
    public static let timersKey = "timers"
    public static let timestampKey = "timersLastModified"
    public static let cloudKey = "timerList"
    public static let hoursKey = "countdownHoursAt72"
    public static let migrationKey = "didMigratePreviousAppGroup"

    public static func migrate(from previous: UserDefaults?, to current: UserDefaults) {
        guard !current.bool(forKey: migrationKey) else { return }
        for (key, value) in previous?.persistentDomain(forName: previousAppGroupID) ?? [:] {
            current.set(value, forKey: key)
        }
        current.set(true, forKey: migrationKey)
    }

    public static func readTimers(from defaults: UserDefaults?) -> [CountdownTimer] {
        cachedTimers(from: defaults) ?? []
    }

    public static func cachedTimers(from defaults: UserDefaults?) -> [CountdownTimer]? {
        guard let data = defaults?.data(forKey: timersKey) else { return nil }
        return try? JSONDecoder().decode([CountdownTimer].self, from: data)
    }

    public static func hoursPolicy(from defaults: UserDefaults?) -> Bool {
        defaults?.bool(forKey: hoursKey) ?? false
    }

    @discardableResult
    public static func saveHoursPolicy(_ enabled: Bool, to defaults: UserDefaults?,
                                       reload: () -> Void) -> Bool {
        guard let defaults, hoursPolicy(from: defaults) != enabled else { return false }
        defaults.set(enabled, forKey: hoursKey)
        reload()
        return true
    }

    public struct Payload: Codable, Equatable {
        public let timers: [CountdownTimer]
        public let lastModified: Date

        public init(timers: [CountdownTimer], lastModified: Date) {
            self.timers = timers
            self.lastModified = lastModified
        }

        public func isNewer(than other: Date) -> Bool { lastModified > other }
    }
}

public struct TimerList {
    public var timers: [CountdownTimer]

    public init(_ timers: [CountdownTimer] = []) { self.timers = timers }

    public mutating func save(_ timer: CountdownTimer, at now: Date) {
        let normalized = timer.resolved(at: now)
        if let index = timers.firstIndex(where: { $0.id == timer.id }) {
            timers[index] = normalized
        } else {
            timers.append(normalized)
        }
    }

    public var nextRecurrenceDeadline: Date? {
        timers.lazy.filter { $0.recurrence != .none }.map(\.targetDate).min()
    }

    @discardableResult
    public mutating func advanceExpiredRecurringTimers(
        at now: Date, calendar: Calendar = .current,
        persist: ([CountdownTimer]) -> Void, reschedule: ([CountdownTimer]) -> Void,
        reload: () -> Void
    ) -> Bool {
        var advanced: [CountdownTimer] = []
        for index in timers.indices {
            let next = timers[index].resolved(at: now, calendar: calendar)
            if next != timers[index] {
                timers[index] = next
                advanced.append(next)
            }
        }
        guard !advanced.isEmpty else { return false }
        persist(timers)
        reschedule(advanced)
        reload()
        return true
    }
}

import Foundation
import XCTest
@testable import CountdownCore

final class CountdownTests: XCTestCase {
    private var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = TimeZone(secondsFromGMT: 0)!
        return result
    }
    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testRecurrenceEncodingRejectsUnknownCases() throws {
        let expected = ["none", "daily", "weekly", "monthly", "yearly"]
        XCTAssertEqual(RecurrenceType.allCases.map(\.rawValue), expected)
        for (value, raw) in zip(RecurrenceType.allCases, expected) {
            let encoded = Data("\"\(raw)\"".utf8)
            XCTAssertEqual(try JSONEncoder().encode(value), encoded)
            XCTAssertEqual(try JSONDecoder().decode(RecurrenceType.self, from: encoded), value)
        }
        XCTAssertThrowsError(try JSONDecoder().decode(RecurrenceType.self, from: Data("\"biweekly\"".utf8)))
    }

    func testLegacyModelAndRoundTrip() throws {
        let legacy = """
        {"id":"D6EA0A3D-CF80-4295-9386-A59E49425C87","name":"Party","targetDate":0}
        """
        let decoder = JSONDecoder()
        var timer = try decoder.decode(CountdownTimer.self, from: Data(legacy.utf8))
        XCTAssertEqual(timer.recurrence, .none)
        XCTAssertNil(timer.colorHex)
        XCTAssertNil(timer.emoji)
        let weekly = legacy.dropLast() + ",\"recurrence\":\"weekly\"}"
        XCTAssertEqual(try decoder.decode(CountdownTimer.self, from: Data(weekly.utf8)).recurrence, .weekly)
        timer.recurrence = .monthly
        timer.colorHex = "#123456"
        timer.emoji = "🎂"
        XCTAssertEqual(try decoder.decode(CountdownTimer.self, from: JSONEncoder().encode(timer)), timer)
    }

    func testCalendarRecurrenceAndExpiry() {
        let dates: [(RecurrenceType, Date, Date)] = [
            (.daily, date(2026, 7, 3), date(2026, 7, 4)),
            (.weekly, date(2026, 6, 27), date(2026, 7, 4)),
            (.monthly, date(2026, 6, 4), date(2026, 7, 4)),
            (.yearly, date(2025, 7, 4), date(2026, 7, 4))
        ]
        let now = date(2026, 7, 4, 8)
        for (rule, previous, next) in dates {
            let timer = CountdownTimer(name: rule.label, targetDate: previous, recurrence: rule)
            XCTAssertFalse(timer.isComplete(at: now))
            let resolved = timer.resolved(at: now, calendar: calendar)
            XCTAssertEqual(resolved.targetDate, next)
            XCTAssertEqual(resolved.resolved(at: now, calendar: calendar), resolved)
        }
        let expired = CountdownTimer(name: "Expired", targetDate: now)
        XCTAssertTrue(expired.isComplete(at: now))
        XCTAssertTrue(expired.isComplete(at: now.addingTimeInterval(1)))
        XCTAssertFalse(expired.isComplete(at: now.addingTimeInterval(-1)))
    }

    func testNotificationComponents() {
        let target = date(2026, 7, 4)
        let daily = RecurrenceType.daily.notificationComponents(for: target, calendar: calendar)
        XCTAssertEqual(daily, DateComponents(hour: 9, minute: 0))
        let weekly = RecurrenceType.weekly.notificationComponents(for: target, calendar: calendar)
        XCTAssertEqual(weekly, DateComponents(hour: 9, minute: 0, weekday: 7))
        let monthly = RecurrenceType.monthly.notificationComponents(for: target, calendar: calendar)
        XCTAssertEqual(monthly, DateComponents(day: 4, hour: 9, minute: 0))
        let yearly = RecurrenceType.yearly.notificationComponents(for: target, calendar: calendar)
        XCTAssertEqual(yearly, DateComponents(month: 7, day: 4, hour: 9, minute: 0))
    }

    func testForegroundDeadlineRequestsAllEffectsOnce() {
        let target = date(2026, 7, 4)
        let timer = CountdownTimer(name: "Daily", targetDate: target, recurrence: .daily)
        var list = TimerList([timer])
        var persisted: [[CountdownTimer]] = []
        var scheduled: [[CountdownTimer]] = []
        var reloads = 0
        func advance(at now: Date) -> Bool {
            list.advanceExpiredRecurringTimers(at: now, calendar: calendar,
                persist: { persisted.append($0) }, reschedule: { scheduled.append($0) },
                reload: { reloads += 1 })
        }
        XCTAssertEqual(list.nextRecurrenceDeadline, target)
        XCTAssertFalse(advance(at: target.addingTimeInterval(-1)))
        XCTAssertTrue(advance(at: target))
        let next = date(2026, 7, 5)
        XCTAssertEqual(list.nextRecurrenceDeadline, next)
        XCTAssertEqual(persisted, [list.timers])
        XCTAssertEqual(scheduled, [list.timers])
        XCTAssertEqual(reloads, 1)
        XCTAssertFalse(advance(at: target))
        XCTAssertEqual(timer.resolved(at: target, calendar: calendar).targetDate, next)
        XCTAssertTrue(advance(at: date(2026, 7, 9, 10)))
        XCTAssertEqual(list.nextRecurrenceDeadline, date(2026, 7, 10))
    }

    func testSaveNormalizesRecurrenceAndKeepsListOrder() {
        let now = date(2026, 7, 4)
        let original = CountdownTimer(name: "Later", targetDate: date(2026, 7, 6))
        let earlier = CountdownTimer(name: "Past", targetDate: date(2026, 7, 1, 17))
        var list = TimerList([original])
        list.save(earlier, at: now)
        XCTAssertEqual(list.timers, [original, earlier])
        var edited = earlier
        edited.recurrence = .daily
        list.save(edited, at: now)
        XCTAssertEqual(list.timers.map(\.id), [original.id, earlier.id])
        XCTAssertEqual(list.timers[1].targetDate, date(2026, 7, 4, 17))
    }

    func testDisplayBoundariesAndGroupedWidgetDays() {
        let now = date(2026, 7, 4)
        let off = CountdownPolicy()
        let on = CountdownPolicy(hoursAt72: true)
        let hour: TimeInterval = 3600
        XCTAssertEqual(off.unit(for: 24 * hour - 1), .hours)
        XCTAssertEqual(off.unit(for: 24 * hour), .days)
        XCTAssertEqual(on.unit(for: 72 * hour), .hours)
        XCTAssertEqual(on.unit(for: 72 * hour + 1), .days)
        for policy in [off, on] {
            XCTAssertEqual(policy.unit(for: -1), .past)
            XCTAssertEqual(policy.unit(for: 0), .past)
            XCTAssertEqual(policy.unit(for: hour - 1), .minutes)
            XCTAssertEqual(policy.unit(for: hour), .hours)
        }
        let locale = Locale(identifier: "en_US")
        XCTAssertEqual(on.summary(until: now.addingTimeInterval(30.5 * hour), from: now, locale: locale).value, "30.5")
        let long = now.addingTimeInterval(1234.5 * 86400)
        XCTAssertEqual(off.summary(until: long, from: now, grouped: true, locale: locale).value, "1,234.5")
        XCTAssertEqual(off.summary(until: long, from: now, locale: locale).value, "1234.5")
    }

    func testDetailAndWidgetUseTheSamePolicy() {
        let now = date(2026, 7, 4)
        let target = now.addingTimeInterval(42 * 3600)
        let enabled = CountdownPolicy(hoursAt72: true)
        let disabled = CountdownPolicy()
        XCTAssertEqual(enabled.detail(until: target, from: now, calendar: calendar).map(\.value), [42, 0, 0])
        XCTAssertEqual(disabled.detail(until: target, from: now, calendar: calendar).map(\.value), [1, 18, 0, 0])
        XCTAssertEqual(enabled.summary(until: target, from: now, grouped: true).unit, .hours)
        XCTAssertEqual(disabled.summary(until: target, from: now, grouped: true).unit, .days)
        XCTAssertEqual(disabled.detail(until: now.addingTimeInterval(45 * 60), from: now).map(\.label),
                       ["Minutes", "Seconds"])
        XCTAssertEqual(disabled.detail(until: date(2026, 7, 11), from: now, calendar: calendar).map(\.value),
                       [7, 0, 0, 0])
        XCTAssertEqual(disabled.detail(until: date(2026, 9, 7), from: now, calendar: calendar).map(\.value),
                       [2, 3, 0, 0, 0])
    }

    func testWidgetTimelineIncludesBoundaryAndExpiry() {
        let now = date(2026, 7, 4)
        let expiry = now.addingTimeInterval(3660)
        let timer = CountdownTimer(name: "Soon", targetDate: expiry)
        let entries = WidgetSchedule.dates(from: now, timer: timer, hoursAt72: false)
        XCTAssertEqual(entries.first, now)
        XCTAssertTrue(entries.contains(expiry))
        XCTAssertTrue(entries.contains(expiry.addingTimeInterval(-3599)))
        XCTAssertTrue(zip(entries, entries.dropFirst()).allSatisfy { $1.timeIntervalSince($0) <= 900 })
    }

    func testPreferenceDefaultsAndReloadsOnlyAfterChanges() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertFalse(TimerData.hoursPolicy(from: defaults))
        var reloads = 0
        XCTAssertTrue(TimerData.saveHoursPolicy(true, to: defaults) { reloads += 1 })
        XCTAssertTrue(TimerData.hoursPolicy(from: UserDefaults(suiteName: suite)))
        XCTAssertFalse(TimerData.saveHoursPolicy(true, to: defaults) { reloads += 1 })
        XCTAssertTrue(TimerData.saveHoursPolicy(false, to: defaults) { reloads += 1 })
        XCTAssertFalse(TimerData.hoursPolicy(from: UserDefaults(suiteName: suite)))
        XCTAssertFalse(TimerData.saveHoursPolicy(true, to: nil) { reloads += 1 })
        XCTAssertEqual(reloads, 2)
    }

    func testMigrationCopiesAllKeysOnceAndSharedReaderDecodesTimers() throws {
        let suite = UUID().uuidString
        let current = try XCTUnwrap(UserDefaults(suiteName: suite))
        let old = try XCTUnwrap(UserDefaults(suiteName: TimerData.previousAppGroupID))
        let saved = old.persistentDomain(forName: TimerData.previousAppGroupID)
        defer {
            current.removePersistentDomain(forName: suite)
            if let saved { old.setPersistentDomain(saved, forName: TimerData.previousAppGroupID) }
            else { old.removePersistentDomain(forName: TimerData.previousAppGroupID) }
        }
        let timer = CountdownTimer(name: "Party", targetDate: date(2026, 7, 4))
        let bytes = try JSONEncoder().encode([timer])
        old.setPersistentDomain([TimerData.timersKey: bytes, TimerData.hoursKey: true, "sync": 7],
                                forName: TimerData.previousAppGroupID)
        TimerData.migrate(from: old, to: current)
        XCTAssertEqual(TimerData.readTimers(from: current), [timer])
        XCTAssertTrue(TimerData.hoursPolicy(from: current))
        XCTAssertEqual(current.integer(forKey: "sync"), 7)
        current.set(8, forKey: "sync")
        TimerData.migrate(from: old, to: current)
        XCTAssertEqual(current.integer(forKey: "sync"), 8)
        current.set(Data([0]), forKey: TimerData.timersKey)
        XCTAssertEqual(TimerData.readTimers(from: current), [])
    }

    func testCloudPayloadRoundTripAndStrictNewness() throws {
        let now = date(2026, 7, 4)
        let timer = CountdownTimer(name: "Synced", targetDate: now)
        let payload = TimerData.Payload(timers: [timer], lastModified: now)
        let decoded = try JSONDecoder().decode(TimerData.Payload.self, from: JSONEncoder().encode(payload))
        XCTAssertEqual(decoded, payload)
        XCTAssertTrue(decoded.isNewer(than: now.addingTimeInterval(-1)))
        XCTAssertFalse(decoded.isNewer(than: now))
        XCTAssertFalse(decoded.isNewer(than: now.addingTimeInterval(1)))
    }
}

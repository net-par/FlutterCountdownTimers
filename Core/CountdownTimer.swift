import Foundation

public enum RecurrenceType: String, Codable, CaseIterable {
    case none, daily, weekly, monthly, yearly

    public var label: String { rawValue.capitalized }

    public func notificationComponents(for date: Date, calendar: Calendar = .current) -> DateComponents {
        var fields: Set<Calendar.Component> = [.hour, .minute]
        switch self {
        case .none, .daily: break
        case .weekly: fields.insert(.weekday)
        case .monthly: fields.insert(.day)
        case .yearly: fields.formUnion([.month, .day])
        }
        return calendar.dateComponents(fields, from: date)
    }
}

public struct CountdownTimer: Codable, Identifiable, Equatable {
    public let id: UUID
    public var name: String
    public var targetDate: Date
    public var emoji: String?
    public var recurrence: RecurrenceType
    public var colorHex: String?

    public init(id: UUID = UUID(), name: String, targetDate: Date, emoji: String? = nil,
                recurrence: RecurrenceType = .none, colorHex: String? = nil) {
        self.id = id
        self.name = name
        self.targetDate = targetDate
        self.emoji = emoji
        self.recurrence = recurrence
        self.colorHex = colorHex
    }

    enum CodingKeys: String, CodingKey { case id, name, targetDate, emoji, recurrence, colorHex }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        targetDate = try values.decode(Date.self, forKey: .targetDate)
        emoji = try values.decodeIfPresent(String.self, forKey: .emoji)
        recurrence = try values.decodeIfPresent(RecurrenceType.self, forKey: .recurrence) ?? .none
        colorHex = try values.decodeIfPresent(String.self, forKey: .colorHex)
    }

    public func isComplete(at now: Date) -> Bool {
        recurrence == .none && targetDate <= now
    }

    public func resolved(at now: Date, calendar: Calendar = .current) -> Self {
        guard recurrence != .none, targetDate <= now else { return self }
        var result = self
        var components = recurrence.notificationComponents(for: targetDate, calendar: calendar)
        components.second = calendar.component(.second, from: targetDate)
        // Match the same calendar pattern as the repeating OS notification.
        if let next = calendar.nextDate(after: now, matching: components, matchingPolicy: .strict),
           next > now {
            result.targetDate = next
        }
        return result
    }
}

public struct CountdownPolicy {
    public enum Unit: String { case past = "Past", minutes = "MINUTES", hours = "HOURS", days = "DAYS" }

    public let hoursAt72: Bool
    public init(hoursAt72: Bool = false) { self.hoursAt72 = hoursAt72 }

    public func unit(for seconds: TimeInterval) -> Unit {
        if seconds <= 0 { return .past }
        if seconds < 3600 { return .minutes }
        if hoursAt72 ? seconds <= 72 * 3600 : seconds < 24 * 3600 { return .hours }
        return .days
    }

    public func summary(until target: Date, from now: Date, grouped: Bool = false,
                        locale: Locale = .current) -> (value: String, unit: Unit) {
        let seconds = target.timeIntervalSince(now)
        let unit = unit(for: seconds)
        switch unit {
        case .past: return ("Past", unit)
        case .minutes: return (String(Int(seconds / 60)), unit)
        case .hours, .days:
            let formatter = NumberFormatter()
            formatter.locale = locale
            formatter.numberStyle = .decimal
            formatter.minimumFractionDigits = 1
            formatter.maximumFractionDigits = 1
            formatter.usesGroupingSeparator = grouped && unit == .days
            let value = seconds / (unit == .hours ? 3600 : 86400)
            return (formatter.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value), unit)
        }
    }

    public struct Cell: Equatable, Identifiable {
        public let label: String
        public let value: Int
        public var id: String { label }
    }

    public func detail(until target: Date, from now: Date, calendar: Calendar = .current) -> [Cell] {
        let duration = target.timeIntervalSince(now)
        let seconds = Int(max(0, duration))
        let minute = Cell(label: "Minutes", value: seconds / 60 % 60)
        let second = Cell(label: "Seconds", value: seconds % 60)
        switch unit(for: duration) {
        case .past, .minutes: return [minute, second]
        case .hours: return [Cell(label: "Hours", value: seconds / 3600), minute, second]
        case .days:
            let end = now.addingTimeInterval(Double(seconds))
            let parts = calendar.dateComponents([.month, .day, .hour, .minute, .second], from: now, to: end)
            let cells = [Cell(label: "Months", value: parts.month ?? 0),
                         Cell(label: "Days", value: parts.day ?? 0),
                         Cell(label: "Hours", value: parts.hour ?? 0),
                         Cell(label: "Minutes", value: parts.minute ?? 0),
                         Cell(label: "Seconds", value: parts.second ?? 0)]
            return Array(cells.dropLast().drop(while: { $0.value == 0 })) + [cells[4]]
        }
    }
}

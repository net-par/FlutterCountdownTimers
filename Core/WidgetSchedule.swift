import Foundation

public enum WidgetSchedule {
    public static func dates(from now: Date, timer: CountdownTimer?, hoursAt72: Bool) -> [Date] {
        let interval: TimeInterval = 15 * 60
        let end = now.addingTimeInterval(16 * interval)
        var dates = Set((0...16).map { now.addingTimeInterval(Double($0) * interval) })
        if let timer {
            var occurrence = timer.resolved(at: now)
            let hoursBoundary: TimeInterval = hoursAt72 ? 72 * 3600 : 24 * 3600 - 1
            while true {
                let target = occurrence.targetDate
                for boundary in [target, target.addingTimeInterval(-3599), target.addingTimeInterval(-hoursBoundary)]
                where boundary > now && boundary <= end {
                    dates.insert(boundary)
                }
                guard occurrence.recurrence != .none, target <= end else { break }
                let next = occurrence.resolved(at: target)
                guard next.targetDate > target else { break }
                occurrence = next
            }
        }
        return dates.sorted()
    }
}

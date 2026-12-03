import AppIntents
import CountdownCore
import SwiftUI
import WidgetKit

struct TimerEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Timer")
    static var defaultQuery = TimerQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct TimerQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [TimerEntity] {
        let byID = Dictionary(choices.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.map { byID[$0] ?? TimerEntity(id: $0, name: "Timer not found") }
    }

    func suggestedEntities() async throws -> [TimerEntity] { choices }

    private var choices: [TimerEntity] {
        TimerData.readTimers(from: UserDefaults(suiteName: TimerData.appGroupID)).map {
            TimerEntity(id: $0.id.uuidString, name: $0.name)
        }
    }
}

struct ChooseTimer: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose a timer"
    static var description = IntentDescription("Select a saved timer from Countdown Timers.")

    @Parameter(title: "Timer", description: "Add a timer in the app if this list is empty.")
    var timer: TimerEntity?
}

struct CountdownEntry: TimelineEntry {
    let date: Date
    var timer: CountdownTimer?
    var selected = false
    var hoursAt72 = false
}

struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: .now, timer: CountdownTimer(name: "Vacation",
                       targetDate: .now.addingTimeInterval(86400 * 12)), selected: true)
    }

    func snapshot(for configuration: ChooseTimer, in context: Context) async -> CountdownEntry {
        context.isPreview && configuration.timer == nil
            ? placeholder(in: context)
            : entries(for: configuration, from: .now)[0]
    }

    func timeline(for configuration: ChooseTimer, in context: Context) async -> Timeline<CountdownEntry> {
        Timeline(entries: entries(for: configuration, from: .now), policy: .atEnd)
    }

    private func entries(for configuration: ChooseTimer, from now: Date) -> [CountdownEntry] {
        let defaults = UserDefaults(suiteName: TimerData.appGroupID)
        let cached = TimerData.cachedTimers(from: defaults)
        let timer = cached?.first { $0.id.uuidString == configuration.timer?.id }
        let hoursAt72 = TimerData.hoursPolicy(from: defaults)
        return WidgetSchedule.dates(from: now, timer: timer, hoursAt72: hoursAt72).map { date in
            CountdownEntry(date: date, timer: timer?.resolved(at: date),
                           selected: cached != nil && configuration.timer != nil, hoursAt72: hoursAt72)
        }
    }
}

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let timer = entry.timer {
                let summary = CountdownPolicy(hoursAt72: entry.hoursAt72)
                    .summary(until: timer.targetDate, from: entry.date, grouped: true)
                Text(timer.name).font(.headline).lineLimit(2)
                Spacer(minLength: 0)
                Text(summary.value)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .minimumScaleFactor(0.45)
                    .lineLimit(1)
                if summary.unit != .past {
                    Text(summary.unit.rawValue).font(.caption.weight(.semibold)).tracking(0.6)
                }
                if family == .systemMedium {
                    Text(timer.targetDate.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
            } else {
                Text(entry.selected ? "Timer not found" : "No timer selected").font(.headline)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .containerBackground(for: .widget) {
            Color(red: 21 / 255, green: 23 / 255, blue: 28 / 255)
        }
    }
}

@main
struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "CountdownWidget", intent: ChooseTimer.self, provider: CountdownProvider()) {
            CountdownWidgetView(entry: $0)
        }
        .configurationDisplayName("Countdown Timer")
        .description("Keep a saved countdown on your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

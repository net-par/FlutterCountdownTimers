import CountdownCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.openURL) private var openURL
    @State private var path: [UUID] = []
    @State private var editor: Editor?
    @State private var settings = false
    @State private var editMode: EditMode = .inactive
    @State private var rowFrames: [UUID: CGRect] = [:]
    @State private var releaseLinkUnavailable = false

    struct Editor: Identifiable {
        var timer: CountdownTimer
        var isNew = false
        var id: UUID { timer.id }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if store.timers.isEmpty {
                    ContentUnavailableView("No timers yet", systemImage: "hourglass",
                                           description: Text("Add a timer for a date you’re looking forward to."))
                } else {
                    timerList
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.countdownBackground)
            .safeAreaInset(edge: .bottom, spacing: 0) { footer }
            .navigationTitle("Countdown Timers")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if editMode.isEditing {
                        Button("Done") { editMode = .inactive }
                    } else {
                        Button("Add Timer", systemImage: "plus") {
                            editor = Editor(timer: CountdownTimer(name: "", targetDate: .now.addingTimeInterval(3600)),
                                            isNew: true)
                        }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("addTimer")
                    }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let timer = store.timers.first(where: { $0.id == id }) {
                    DetailView(timer: timer, hoursAt72: store.hoursAt72, done: { path = [] },
                               edit: { editor = Editor(timer: timer) })
                } else {
                    ContentUnavailableView("Timer not found", systemImage: "hourglass")
                }
            }
        }
        .environment(\.editMode, $editMode)
        .sheet(item: $editor) { item in
            TimerEditor(timer: item.timer, isNew: item.isNew, save: store.save)
        }
        .sheet(isPresented: $settings) { settingsView }
        .alert("Link unavailable", isPresented: $releaseLinkUnavailable) {
            Button("OK", role: .cancel) {}
        }
        .onChange(of: store.notificationDestination, initial: true) { _, id in
            guard let id else { return }
            if store.timers.contains(where: { $0.id == id && $0.recurrence == .none }) {
                editor = nil
                settings = false
                editMode = .inactive
                path = [id]
            }
            store.notificationDestination = nil
        }
    }

    private var timerList: some View {
        List {
            ForEach(store.timers) { timer in
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let display = timer.resolved(at: context.date)
                    let summary = CountdownPolicy(hoursAt72: store.hoursAt72)
                        .summary(until: display.targetDate, from: context.date)
                    HStack(spacing: 12) {
                        Button {
                            if !editMode.isEditing { path.append(timer.id) }
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    if let emoji = timer.emoji, !emoji.isEmpty { Text(emoji) }
                                    Text(timer.name)
                                }
                                .font(.system(size: 28, weight: .bold, design: .monospaced))
                                .lineLimit(2)
                                .foregroundStyle(.white)
                                Text(display.targetDate.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                if timer.recurrence != .none {
                                    Text("↺ \(timer.recurrence.label)").font(.caption)
                                }
                            }
                            .foregroundStyle(Color.countdownSecondary)
                            .foregroundStyle(.white, Color.countdownSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("timer-\(timer.name)")
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(summary.value).font(.system(size: 28, weight: .bold, design: .monospaced))
                            if summary.unit != .past {
                                Text(summary.unit.rawValue)
                                    .font(.system(size: 11, weight: .semibold))
                                    .tracking(0.6)
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .padding(14)
                    .background(Color(timerHex: timer.colorHex) ?? .white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 16))
                    .contentShape(Rectangle())
                    .background {
                        GeometryReader { geometry in
                            Color.clear.preference(key: TimerRowFrames.self,
                                                   value: [timer.id: geometry.frame(in: .global)])
                        }
                    }
                    .simultaneousGesture(reorderGesture(for: timer.id))
                }
                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .onDelete(perform: editMode.isEditing ? nil : store.remove)
            .onMove { offsets, destination in
                store.move(offsets, to: destination)
                editMode = .inactive
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .onPreferenceChange(TimerRowFrames.self) { rowFrames = $0 }
    }

    private func reorderGesture(for id: UUID) -> some Gesture {
        LongPressGesture()
            .sequenced(before: DragGesture(minimumDistance: 8, coordinateSpace: .global))
            .onChanged { phase in
                if case .second(true, _) = phase { editMode = .active }
            }
            .onEnded { phase in
                guard case .second(true, let drag?) = phase,
                      let from = store.timers.firstIndex(where: { $0.id == id }),
                      let row = rowFrames.min(by: {
                          abs($0.value.midY - drag.location.y) < abs($1.value.midY - drag.location.y)
                      }),
                      let to = store.timers.firstIndex(where: { $0.id == row.key }) else { return }
                if from != to {
                    store.move(IndexSet(integer: from), to: from < to ? to + 1 : to)
                }
                editMode = .inactive
            }
    }

    private var footer: some View {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? ""
        return ZStack(alignment: .trailing) {
            Text("Version \(version) (\(build))")
                .font(.caption2)
                .foregroundStyle(Color.countdownSecondary)
                .frame(maxWidth: .infinity)
            Menu {
                Button("Settings", systemImage: "gearshape") { settings = true }
                    .accessibilityIdentifier("countdownSettings")
                Button("Privacy Policy", systemImage: "hand.raised") { openReleaseLink("PrivacyPolicyURL") }
                    .accessibilityIdentifier("privacyPolicy")
                Button("Support", systemImage: "questionmark.circle") { openReleaseLink("SupportURL") }
                    .accessibilityIdentifier("support")
            } label: {
                Image(systemName: "ellipsis.circle").font(.title3).frame(width: 44, height: 44)
            }
            .accessibilityLabel("More options")
            .accessibilityIdentifier("footerMenu")
        }
        .padding(.horizontal, 12)
        .background(Color.countdownBackground)
    }

    private var settingsView: some View {
        NavigationStack {
            Form {
                Toggle("Show hours at 72 hours remaining", isOn: Binding(
                    get: { store.hoursAt72 }, set: store.setHoursPolicy))
                    .accessibilityIdentifier("hoursAt72")
            }
            .scrollContentBackground(.hidden)
            .background(Color.countdownBackground)
            .navigationTitle("Settings")
            .toolbar { Button("Done") { settings = false } }
        }
    }

    private func openReleaseLink(_ key: String) {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              let url = URL(string: value), url.scheme == "https", url.host != nil else {
            releaseLinkUnavailable = true
            return
        }
        openURL(url)
    }
}

private struct TimerRowFrames: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]

    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

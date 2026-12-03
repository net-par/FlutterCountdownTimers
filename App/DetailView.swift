import CountdownCore
import SwiftUI
import UIKit

struct DetailView: View {
    let timer: CountdownTimer
    let hoursAt72: Bool
    let done: () -> Void
    let edit: () -> Void
    @State private var shared: SharedImage?
    @Environment(\.displayScale) private var scale

    private struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let display = timer.resolved(at: now)
            let complete = timer.isComplete(at: now)
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 12) {
                        if complete {
                            completion
                        } else {
                            presentation(for: display, at: now)
                            Text(display.targetDate.formatted(date: .long, time: .shortened))
                                .foregroundStyle(Color.countdownSecondary)
                            if timer.recurrence != .none {
                                Text("↺ \(timer.recurrence.label)")
                                    .foregroundStyle(Color.countdownSecondary)
                            }
                        }
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
            }
            .background { background(complete: complete).ignoresSafeArea() }
            .toolbarBackground(background(complete: complete), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Edit", action: edit)
                    if !complete {
                        Button("Share", systemImage: "square.and.arrow.up") {
                            share(display, at: now)
                        }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("shareTimer")
                    }
                }
            }
        }
        .navigationTitle(timer.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shared) { item in ActivitySheet(image: item.image) }
    }

    private var completion: some View {
        VStack(spacing: 16) {
            if let emoji = timer.emoji, !emoji.isEmpty { Text(emoji).font(.system(size: 76)) }
            Text(timer.name).font(.system(size: 34, weight: .bold))
            Text("It's time!").font(.title2.bold())
            Text(timer.targetDate.formatted(date: .long, time: .shortened))
                .foregroundStyle(Color.countdownSecondary)
            Button("Done", action: done).buttonStyle(.borderedProminent)
                .accessibilityIdentifier("completionDone")
        }
        .padding(24)
    }

    private func background(complete: Bool = false) -> Color {
        complete ? .countdownBackground : Color(timerHex: timer.colorHex) ?? .countdownBackground
    }

    private func presentation(for display: CountdownTimer, at now: Date) -> some View {
        let cells = CountdownPolicy(hoursAt72: hoursAt72).detail(until: display.targetDate, from: now)
        return VStack(spacing: 24) {
            Text(timer.name).font(.system(size: 34, weight: .bold))
            HStack(spacing: 8) {
                ForEach(cells) { cell in
                    VStack(spacing: 4) {
                        Text(cell.value, format: .number.grouping(.never))
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .minimumScaleFactor(0.45)
                        Text(cell.label).font(.caption.weight(.semibold)).minimumScaleFactor(0.65)
                            .foregroundStyle(Color.countdownSecondary)
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: 480)
        .background(background())
    }

    private func share(_ display: CountdownTimer, at now: Date) {
        let renderer = ImageRenderer(content: presentation(for: display, at: now))
        renderer.proposedSize = ProposedViewSize(width: 390, height: nil)
        renderer.scale = scale
        if let image = renderer.uiImage { shared = SharedImage(image: image) }
    }
}

private struct ActivitySheet: UIViewControllerRepresentable {
    let image: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

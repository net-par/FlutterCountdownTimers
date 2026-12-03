import CountdownCore
import SwiftUI
import UIKit

struct TimerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var timer: CountdownTimer
    let isNew: Bool
    let save: (CountdownTimer) -> Void
    @State private var customColor: Bool
    @State private var selection: Color

    init(timer: CountdownTimer, isNew: Bool, save: @escaping (CountdownTimer) -> Void) {
        _timer = State(initialValue: timer)
        self.isNew = isNew
        self.save = save
        _customColor = State(initialValue: timer.colorHex != nil)
        _selection = State(initialValue: Color(timerHex: timer.colorHex) ?? .countdownAccent)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Event name", text: $timer.name)
                    .accessibilityIdentifier("eventName")
                EmojiField(text: Binding(get: { timer.emoji ?? "" }, set: { timer.emoji = $0 }))
                    .frame(minHeight: 28)
                DatePicker("Event date", selection: $timer.targetDate)
                Picker("Repeat", selection: $timer.recurrence) {
                    ForEach(RecurrenceType.allCases, id: \.self) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.menu)
                Toggle("Custom color", isOn: $customColor)
                ColorPicker("Timer color", selection: $selection, supportsOpacity: false)
                    .disabled(!customColor)
            }
            .scrollContentBackground(.hidden)
            .background(Color.countdownBackground)
            .navigationTitle(isNew ? "Add Timer" : "Edit Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        timer.name = trimmedName
                        timer.emoji = timer.emoji.flatMap { $0.isEmpty ? nil : $0 }
                        timer.colorHex = customColor ? hexColor : nil
                        save(timer)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                    .accessibilityIdentifier("saveTimer")
                }
            }
        }
    }

    private var trimmedName: String { timer.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var hexColor: String? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        guard UIColor(selection).getRed(&red, green: &green, blue: &blue, alpha: nil) else { return nil }
        let rgb = [red, green, blue].map { Int((min(max($0, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2])
    }
}

private struct EmojiField: UIViewRepresentable {
    @Binding var text: String

    final class Field: UITextField {
        override var textInputMode: UITextInputMode? {
            UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" } ?? super.textInputMode
        }
    }

    final class Coordinator: NSObject {
        var text: Binding<String>
        init(_ text: Binding<String>) { self.text = text }
        @objc func edited(_ field: UITextField) {
            let last = field.text?.last.map(String.init) ?? ""
            field.text = last
            text.wrappedValue = last
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator($text) }

    func makeUIView(context: Context) -> Field {
        let field = Field()
        field.placeholder = "Emoji (optional)"
        field.accessibilityLabel = "Emoji (optional)"
        field.textColor = .white
        field.font = .preferredFont(forTextStyle: .body)
        field.addTarget(context.coordinator, action: #selector(Coordinator.edited(_:)), for: .editingChanged)
        return field
    }

    func updateUIView(_ field: Field, context: Context) {
        context.coordinator.text = $text
        if field.text != text { field.text = text }
    }
}

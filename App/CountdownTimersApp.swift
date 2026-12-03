import CountdownCore
import SwiftUI

@main
@MainActor
struct CountdownTimersApp: App {
    @StateObject private var store = TimerStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(.countdownAccent)
                .onChange(of: scenePhase, initial: true) { _, phase in
                    store.setActive(phase == .active)
                }
        }
    }
}

extension Color {
    static let countdownBackground = Color(red: 21 / 255, green: 23 / 255, blue: 28 / 255)
    static let countdownAccent = Color(red: 90 / 255, green: 107 / 255, blue: 1)
    static let countdownSecondary = Color.white.opacity(0.55)

    init?(timerHex: String?) {
        guard let value = timerHex else { return nil }
        let digits = value.hasPrefix("#") ? String(value.dropFirst()) : value
        guard digits.count == 6, let hex = UInt32(digits, radix: 16) else { return nil }
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

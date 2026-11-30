import SwiftUI
import SwiftData

@main
struct ReadyKitApp: App {
    var body: some Scene {
        WindowGroup {
            ReadyKitRootView()
        }
        .modelContainer(for: EmergencyItem.self)
    }
}


private struct ReadyKitRootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    var body: some View {
        ContentView()
            .task { await refreshReminders() }
            .onChange(of: phase) { _, value in
                if value == .active { Task { await refreshReminders() } }
            }
    }
    private func refreshReminders() async {
        do { _ = try await NotificationManager.shared.refresh(context: context) }
        catch { UserDefaults.standard.set(true, forKey: "notificationSchedulingFailed") }
    }
}

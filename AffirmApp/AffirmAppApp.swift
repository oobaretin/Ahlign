import SwiftUI

@main
struct AffirmAppApp: App {
    @StateObject private var subscriptions = SubscriptionManager()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(subscriptions)
                .task {
                    let settings = SessionStore.loadSettings()
                    guard settings.dailyReminderEnabled else { return }
                    await NotificationScheduler.syncDailyReminder(
                        enabled: true,
                        hour: settings.reminderHour,
                        minute: settings.reminderMinute
                    )
                }
        }
    }
}
import SwiftUI

struct SettingsSheetView: View {
    @ObservedObject var store: HydrationStore
    @ObservedObject var notifications: NotificationManager
    @Environment(\.dismiss) private var dismiss
    @State private var sentTestAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                MayaTheme.creamBackground.ignoresSafeArea()

                List {
                    Section {
                        Toggle(isOn: $store.remindersEnabled) {
                            Label("Hourly Reminders", systemImage: "bell.badge.fill")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                        }
                        .tint(MayaTheme.aquaPrimary)
                        .onChange(of: store.remindersEnabled) { _, _ in
                            Task { await notifications.rescheduleHourlyReminders() }
                        }

                        if store.remindersEnabled {
                            Picker("Start Hour", selection: $store.reminderStartHour) {
                                ForEach(6..<22, id: \.self) { hour in
                                    Text(formatHour(hour)).tag(hour)
                                }
                            }
                            .onChange(of: store.reminderStartHour) { _, newStart in
                                if store.reminderEndHour < newStart {
                                    store.reminderEndHour = newStart
                                }
                                Task { await notifications.rescheduleHourlyReminders() }
                            }

                            Picker("End Hour", selection: $store.reminderEndHour) {
                                ForEach(store.reminderStartHour...23, id: \.self) { hour in
                                    Text(formatHour(hour)).tag(hour)
                                }
                            }
                            .onChange(of: store.reminderEndHour) { _, _ in
                                Task { await notifications.rescheduleHourlyReminders() }
                            }
                        }

                        Button {
                            Task {
                                await notifications.sendTestNotification(delaySeconds: 5)
                                sentTestAlert = true
                            }
                        } label: {
                            HStack {
                                Label(
                                    sentTestAlert
                                        ? "Buzzing in 5s (lock phone to test Watch!)"
                                        : "Send Test Alert in 5s",
                                    systemImage: "applewatch.radiowaves.left.and.right"
                                )
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaDeep)
                            }
                        }
                    } header: {
                        Text("Hourly Notifications (iPhone + Watch)")
                    } footer: {
                        Text("Runs 100% locally offline every hour from \(formatHour(store.reminderStartHour)) to \(formatHour(store.reminderEndHour)). To mirror to Apple Watch: open the Watch app → Notifications → turn on Hydrate Maya.")
                    }
                    .listRowBackground(Color.white.opacity(0.9))

                    Section("Fun & Utilities") {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                withAnimation(.spring()) {
                                    store.hasCompletedNamePrank = false
                                }
                            }
                        } label: {
                            Label("Replay \"just joking, i know you're Maya\" Intro", systemImage: "sparkles")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                        }

                        Button(role: .destructive) {
                            store.resetToday()
                            dismiss()
                        } label: {
                            Label("Reset Today's Water Bottle", systemImage: "arrow.counterclockwise")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.9))
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Hydration Settings 🪴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(MayaTheme.aquaDeep)
                }
            }
        }
    }

    private func formatHour(_ hour: Int) -> String {
        let suffix = hour >= 12 ? "PM" : "AM"
        let display = hour % 12 == 0 ? 12 : hour % 12
        return "\(display):00 \(suffix)"
    }
}

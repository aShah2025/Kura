//
//  NotificationsSettingsView.swift
//  Kura
//

import SwiftUI
import UserNotifications

struct NotificationsSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("fastingRemindersEnabled") private var fastingRemindersEnabled = false
    @AppStorage("mealRemindersEnabled") private var mealRemindersEnabled = false
    @AppStorage("waterRemindersEnabled") private var waterRemindersEnabled = false
    @AppStorage("dailySummaryEnabled") private var dailySummaryEnabled = false
    
    @State private var notificationsAuthorized = false
    @State private var showingSettings = false
    
    var body: some View {
        NavigationView {
            List {
                if !notificationsAuthorized {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.orange)
                            
                            Text("Notifications Disabled")
                                .font(.headline)
                                .fontWeight(.bold)
                            
                            Text("Enable notifications in Settings to receive reminders")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button(action: {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }) {
                                Text("Open Settings")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.vertical)
                    }
                } else {
                    Section(header: Text("Fasting Reminders")) {
                        Toggle("Fast Start Reminders", isOn: $fastingRemindersEnabled)
                        
                        if fastingRemindersEnabled {
                            Text("Get notified when it's time to start your scheduled fasts")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Section(header: Text("Meal Reminders")) {
                        Toggle("Meal Logging Reminders", isOn: $mealRemindersEnabled)
                        
                        if mealRemindersEnabled {
                            Text("Reminds you to log your meals throughout the day")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Section(header: Text("Hydration Reminders")) {
                        Toggle("Water Intake Reminders", isOn: $waterRemindersEnabled)
                        
                        if waterRemindersEnabled {
                            Text("Stay hydrated with regular water reminders")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Section(header: Text("Daily Summary")) {
                        Toggle("Daily Progress Summary", isOn: $dailySummaryEnabled)
                        
                        if dailySummaryEnabled {
                            Text("Get a nightly summary of your nutrition and fasting progress")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            checkNotificationAuthorization()
        }
    }
    
    private func checkNotificationAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                notificationsAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
}

#Preview {
    NotificationsSettingsView()
}

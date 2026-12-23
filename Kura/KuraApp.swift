//
//  KuraApp.swift
//  Kura
//

import SwiftUI
import SwiftData

@main
struct KuraApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            FastingSession.self,
            FoodEntry.self,
            DietPlan.self,
            StreakData.self,
            UserPreferences.self,
            Achievement.self,
            ChatMessage.self,
            WorkoutData.self,
            DailyActivity.self,
            FoodRestriction.self,
            WaterIntake.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}

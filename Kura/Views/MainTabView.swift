//
//  MainTabView.swift
//  Kura
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]
    
    @State private var selectedTab = 0
    @State private var showingProfile = false
    
    private var userProfile: UserProfile? {
        userProfiles.first
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Home Tab
            HomeView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Home")
                }
                .tag(0)
            
            // Fasting Tab
            FastingMainView()
                .tabItem {
                    Image(systemName: "clock.fill")
                    Text("Fasting")
                }
                .tag(1)
            
            // Diet Tab
            DietMainView()
                .tabItem {
                    Image(systemName: "leaf.fill")
                    Text("Diet")
                }
                .tag(2)
            
            // Fitness Tab
            FitnessDashboardView()
                .tabItem {
                    Image(systemName: "figure.run")
                    Text("Fitness")
                }
                .tag(3)
            
            // Calendar Tab
            CalendarView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("Calendar")
                }
                .tag(4)
            
            // Stats Tab
            StatsView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Stats")
                }
                .tag(5)
        }
        .accentColor(.blue)
        .onAppear {
            createDefaultProfileIfNeeded()
        }
    }
    
    private func createDefaultProfileIfNeeded() {
        if userProfiles.isEmpty {
            let defaultProfile = UserProfile(name: "Kura User")
            modelContext.insert(defaultProfile)
            try? modelContext.save()
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [UserProfile.self, FastingSession.self, DietPlan.self, FoodEntry.self, StreakData.self])
}

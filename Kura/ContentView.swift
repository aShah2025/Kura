//
//  ContentView.swift
//  Kura
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    @State private var hasSeenTutorial = UserDefaults.standard.bool(forKey: "hasSeenTutorial")
    @State private var showTutorial = false
    
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        Group {
            if hasCompletedOnboarding {
                MainTabView()
                    .onAppear {
                        // Configure services with model context
                        UserPreferencesService.shared.configure(with: modelContext)
                        AchievementService.shared.configure(with: modelContext)
                        
                        // Show tutorial if not seen
                        if !hasSeenTutorial {
                            showTutorial = true
                        }
                    }
                    .fullScreenCover(isPresented: $showTutorial) {
                        WelcomeTutorialView()
                            .onDisappear {
                                UserDefaults.standard.set(true, forKey: "hasSeenTutorial")
                                hasSeenTutorial = true
                            }
                    }
            } else {
                OnboardingView()
            }
        }
        .onAppear {
            // Onboarding status is already checked via UserDefaults
        }
        .onReceive(NotificationCenter.default.publisher(for: .onboardingCompleted)) { _ in
            hasCompletedOnboarding = true
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}

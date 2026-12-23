//
//  WelcomeTutorialView.swift
//  Kura
//

import SwiftUI

struct WelcomeTutorialView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentPage = 0
    @StateObject private var healthKitService = HealthKitService()
    
    let totalPages = 5
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.green.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Text("Skip")
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                            .padding()
                    }
                }
                
                TabView(selection: $currentPage) {
                    WelcomePageView().tag(0)
                    FoodScanningTutorialView().tag(1)
                    WaterLoggingTutorialView().tag(2)
                    AppleHealthTutorialView(healthKitService: healthKitService).tag(3)
                    AICoachTutorialView(onComplete: { dismiss() }).tag(4)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                
                HStack(spacing: 8) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        Circle()
                            .fill(index == currentPage ? Color.blue : Color.gray.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.bottom, 20)
                
                HStack(spacing: 20) {
                    if currentPage > 0 {
                        Button(action: { withAnimation { currentPage -= 1 } }) {
                            Text("Back")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                    }
                    
                    if currentPage < totalPages - 1 {
                        Button(action: { withAnimation { currentPage += 1 } }) {
                            Text("Next")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
        }
    }
}

struct WelcomePageView: View {
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            VStack(spacing: 16) {
                Text("Welcome to Kura!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Your personalized nutrition & fasting companion")
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            VStack(spacing: 12) {
                TutorialFeatureRow(icon: "camera.fill", text: "AI-powered food scanning")
                TutorialFeatureRow(icon: "drop.fill", text: "Water intake tracking")
                TutorialFeatureRow(icon: "heart.fill", text: "Apple Health integration")
                TutorialFeatureRow(icon: "brain.head.profile", text: "Personal AI nutrition coach")
            }
            .padding()
            Spacer()
        }
    }
}

struct FoodScanningTutorialView: View {
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 80))
                .foregroundColor(.orange)
            
            VStack(spacing: 16) {
                Text("Food Scanning")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Snap a photo of your meal and let AI analyze it")
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            VStack(alignment: .leading, spacing: 16) {
                TutorialStep(number: 1, text: "Tap the Breakfast, Lunch, Dinner, or Snack button")
                TutorialStep(number: 2, text: "Take a photo of your food")
                TutorialStep(number: 3, text: "AI identifies ingredients & calculates nutrition")
                TutorialStep(number: 4, text: "Review and log to your diary")
            }
            .padding()
            Spacer()
        }
    }
}

struct WaterLoggingTutorialView: View {
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "drop.fill")
                .font(.system(size: 80))
                .foregroundColor(.cyan)
            
            VStack(spacing: 16) {
                Text("Water Tracking")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Stay hydrated with easy water logging")
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            VStack(alignment: .leading, spacing: 16) {
                TutorialStep(number: 1, text: "Tap the 'Log Water' button")
                TutorialStep(number: 2, text: "Choose a serving size or enter custom amount")
                TutorialStep(number: 3, text: "See your daily total update in real-time")
                TutorialStep(number: 4, text: "Track progress toward your hydration goal")
            }
            .padding()
            Spacer()
        }
    }
}

struct AppleHealthTutorialView: View {
    @ObservedObject var healthKitService: HealthKitService
    @State private var isRequesting = false
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.red)
            
            VStack(spacing: 16) {
                Text("Apple Health")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Connect for personalized recommendations")
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            VStack(alignment: .leading, spacing: 12) {
                DataPointRow(icon: "figure.walk", text: "Steps & Distance")
                DataPointRow(icon: "flame.fill", text: "Calories Burned")
                DataPointRow(icon: "bolt.heart.fill", text: "Exercise Minutes")
                DataPointRow(icon: "heart.fill", text: "Heart Rate")
            }
            .padding()
            
            if healthKitService.isAuthorized {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Connected to Apple Health")
                        .fontWeight(.semibold)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
            } else {
                Button(action: {
                    isRequesting = true
                    Task {
                        try? await healthKitService.requestAuthorization()
                        isRequesting = false
                    }
                }) {
                    HStack {
                        if isRequesting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "heart.circle.fill")
                            Text("Connect Apple Health")
                        }
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isRequesting)
                .padding(.horizontal)
            }
            Spacer()
        }
    }
}

struct AICoachTutorialView: View {
    let onComplete: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 60))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 16) {
                Text("AI Nutrition Coach")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Get personalized guidance powered by GPT")
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            VStack(alignment: .leading, spacing: 16) {
                TutorialStep(number: 1, text: "Ask nutrition questions anytime")
                TutorialStep(number: 2, text: "Get meal recommendations based on your data")
                TutorialStep(number: 3, text: "Receive insights from your eating patterns")
                TutorialStep(number: 4, text: "Learn about food pairings & macros")
            }
            .padding()
            
            Button(action: onComplete) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Get Started")
                }
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                )
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .padding(.horizontal)
            Spacer()
        }
    }
}

struct TutorialFeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)
            Text(text)
                .font(.body)
            Spacer()
        }
    }
}

struct TutorialStep: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color.blue))
            
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
        }
    }
}

struct DataPointRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.red)
                .frame(width: 30)
            Text(text)
                .font(.body)
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
        }
    }
}

#Preview {
    WelcomeTutorialView()
}

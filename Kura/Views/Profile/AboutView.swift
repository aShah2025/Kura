//
//  AboutView.swift
//  Kura
//

import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 32) {
                    // App Icon and Name
                    VStack(spacing: 16) {
                        Image(systemName: "leaf.circle.fill")
                            .font(.system(size: 100))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.blue, .green],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text("Kura")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Your Personalized Nutrition Companion")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Text("Version \(appVersion) (\(buildNumber))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top)
                    
                    // Features
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Features")
                            .font(.headline)
                            .fontWeight(.bold)
                        
                        FeatureItem(
                            icon: "camera.viewfinder",
                            title: "AI Food Recognition",
                            description: "Scan your meals with advanced AI to instantly track nutrition"
                        )
                        
                        FeatureItem(
                            icon: "timer",
                            title: "Intermittent Fasting",
                            description: "Track multiple fasting protocols with beautiful timers"
                        )
                        
                        FeatureItem(
                            icon: "drop.fill",
                            title: "Water Tracking",
                            description: "Monitor your daily hydration with easy logging"
                        )
                        
                        FeatureItem(
                            icon: "heart.circle.fill",
                            title: "Apple Health Integration",
                            description: "Sync with Health app for personalized recommendations"
                        )
                        
                        FeatureItem(
                            icon: "brain.head.profile",
                            title: "AI Nutrition Coach",
                            description: "Get personalized meal recommendations powered by GPT"
                        )
                        
                        FeatureItem(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "Progress Analytics",
                            description: "Track your nutrition and health trends over time"
                        )
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                    
                    // Credits
                    VStack(spacing: 12) {
                        Text("Powered By")
                            .font(.headline)
                            .fontWeight(.bold)
                        
                        VStack(spacing: 8) {
                            Text("OpenAI GPT-4")
                                .font(.subheadline)
                            Text("Apple HealthKit")
                                .font(.subheadline)
                            Text("SwiftUI & SwiftData")
                                .font(.subheadline)
                        }
                        .foregroundColor(.secondary)
                    }
                    
                    // Copyright
                    VStack(spacing: 8) {
                        Text("© 2025 Kura")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("Made with ❤️ for better health")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom)
                }
                .padding()
            }
            .navigationTitle("About Kura")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureItem: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    AboutView()
}

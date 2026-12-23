//
//  PrivacyPolicyView.swift
//  Kura
//

import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Privacy Policy")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Last updated: December 22, 2026")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Introduction
                    PolicySection(
                        title: "Your Privacy Matters",
                        content: "Kura is committed to protecting your privacy. This policy explains how we handle your data and protect your information."
                    )
                    
                    // Data Collection
                    PolicySection(
                        title: "What Data We Collect",
                        content: """
                        • Profile Information: Name, age, gender, height, weight, and health goals
                        • Health Data: Fasting sessions, meal logs, water intake, and activity data
                        • Apple Health Data: Steps, distance, calories burned, exercise, heart rate and workouts (with your permission)
                        • Photos: Food images you scan for AI recognition
                        """
                    )
                    
                    // Data Usage
                    PolicySection(
                        title: "How We Use Your Data",
                        content: """
                        • Personalized Recommendations: AI analyzes your data to suggest meals and insights
                        • Progress Tracking: Display your nutrition trends and achievements
                        • Health Integration: Sync with Apple Health for comprehensive tracking
                        """
                    )
                    
                    // Data Storage
                    PolicySection(
                        title: "Data Storage & Security",
                        content: """
                        • Local Storage: All your data is stored on your device using SwiftData
                        • No Kura Servers: Your data only leaves your device when you use an AI feature
                        • iCloud Backup: If you back up your iPhone to iCloud, the backup includes Kura's data
                        • Apple Health: Health data syncs through Apple's secure HealthKit
                        • Encryption: Your data is encrypted on your device
                        """
                    )
                    
                    // AI Processing
                    PolicySection(
                        title: "AI Processing",
                        content: """
                        • Food Recognition: Your photo is sent to OpenAI, then the names of the foods it finds
                        • AI Coach: Your messages are sent with your age, gender, height, weight, goals, diet plan, fasts and meals
                        • Meal Recommendations: Your age, gender, goals, food restrictions and recent meals are sent, with today's water and Apple Health activity
                        • Your Name: We leave the name in your profile out. The coach sends whatever you type, so leave out anything you want to keep private
                        • Storage at OpenAI: OpenAI may keep requests for up to 30 days to check for abuse
                        """
                    )
                    
                    // Your Rights
                    PolicySection(
                        title: "Your Rights",
                        content: """
                        • Access Your Data: View all your stored information anytime
                        • Export Data: Save your profile, fasts and streaks in JSON format
                        • Delete Data: Delete foods and chats in the app, or delete Kura to remove everything it stored on your device
                        • Revoke Permissions: Control Apple Health access in iOS Settings
                        """
                    )
                    
                    // Third-Party Services
                    PolicySection(
                        title: "Third-Party Services",
                        content: """
                        • OpenAI: AI food recognition, meal recommendations and the AI coach
                        • Apple HealthKit: Health data integration (requires your permission)
                        • No Analytics: We don't use third-party analytics or tracking
                        • No Ads: Kura is ad-free and doesn't share data with advertisers
                        """
                    )
                    
                    // Children's Privacy
                    PolicySection(
                        title: "Children's Privacy",
                        content: "Kura is intended for users 13 years and older. We don't knowingly collect data from children under 13."
                    )
                    
                    // Changes to Policy
                    PolicySection(
                        title: "Policy Updates",
                        content: "We may update this policy occasionally. Significant changes will be communicated through the app. Continued use constitutes acceptance of updates."
                    )
                    
                    // Contact
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Contact Us")
                            .font(.headline)
                            .fontWeight(.bold)
                        
                        Text("Questions about privacy? Contact us at:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("privacy@kuraapp.com")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                            .underline()
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding()
            }
            .navigationTitle("Privacy Policy")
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

struct PolicySection: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .fontWeight(.bold)
            
            Text(content)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    PrivacyPolicyView()
}

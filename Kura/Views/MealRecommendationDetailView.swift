//
//  MealRecommendationDetailView.swift
//  Kura
//

import SwiftUI

struct MealRecommendationDetailView: View {
    let profile: UserProfile?
    let foodEntries: [FoodEntry]
    let healthData: DailyHealthData?
    let waterIntakes: [WaterIntake]
    
    @StateObject private var service = MealRecommendationService()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 100, height: 100)
                            
                            Image(systemName: "sparkles")
                                .font(.system(size: 50))
                                .foregroundColor(.white)
                        }
                        
                        Text("What Should I Eat Today?")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Personalized recommendations based on your data")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top)
                    
                    if service.isLoading {
                        // Loading state
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                            
                            Text("Analyzing your data...")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            Text("GPT is generating personalized recommendations")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    } else if let error = service.error {
                        // Error state
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.orange)
                            
                            Text("Oops!")
                                .font(.headline)
                            
                            Text(error)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button(action: generateRecommendation) {
                                Text("Try Again")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.purple)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding()
                    } else if let recommendation = service.recommendation {
                        // Success state
                        VStack(spacing: 24) {
                            // Title
                            VStack(spacing: 8) {
                                Text(recommendation.title)
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .multilineTextAlignment(.center)
                                
                                Text("Based on your recent activity and eating patterns")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(12)
                            
                            // Recommended Foods
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Recommended Foods")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                ForEach(recommendation.foods, id: \.self) { food in
                                    HStack(spacing: 12) {
                                        Image(systemName: "leaf.circle.fill")
                                            .foregroundColor(.green)
                                        
                                        Text(food)
                                            .font(.body)
                                        
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(10)
                                }
                            }
                            
                            // Reasoning
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Why These Foods?")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                Text(recommendation.reasoning)
                                    .font(.body)
                                    .foregroundColor(.primary)
                                    .lineSpacing(4)
                                    .padding()
                                    .background(Color.blue.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            
                            // Macro breakdown
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Estimated Nutrition")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                VStack(spacing: 12) {
                                    MacroRow(icon: "flame.fill", label: "Calories", value: "\(recommendation.estimatedCalories) kcal", color: .orange)
                                    MacroRow(icon: "bolt.fill", label: "Protein", value: "\(recommendation.estimatedProtein)g", color: .red)
                                    MacroRow(icon: "leaf.fill", label: "Carbs", value: "\(recommendation.estimatedCarbs)g", color: .green)
                                    MacroRow(icon: "drop.fill", label: "Fat", value: "\(recommendation.estimatedFat)g", color: .blue)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                            }
                            
                            // Refresh button
                            Button(action: generateRecommendation) {
                                HStack {
                                    Image(systemName: "arrow.clockwise")
                                    Text("Get New Recommendation")
                                }
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
                                )
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    } else {
                        // Initial state
                        VStack(spacing: 20) {
                            VStack(alignment: .leading, spacing: 12) {
                                MealInfoRow(icon: "chart.line.uptrend.xyaxis", text: "Analyzes your recent eating patterns")
                                MealInfoRow(icon: "heart.circle.fill", text: "Considers your activity & calories burned")
                                MealInfoRow(icon: "fork.knife.circle.fill", text: "Respects your dietary preferences")
                                MealInfoRow(icon: "brain.head.profile", text: "Powered by GPT for smart suggestions")
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            
                            Button(action: generateRecommendation) {
                                HStack {
                                    Image(systemName: "sparkles")
                                    Text("Generate Recommendation")
                                }
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
                                )
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding()
            }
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
    
    private func generateRecommendation() {
        Task {
            await service.generateRecommendation(
                userProfile: profile,
                recentFoodEntries: foodEntries,
                healthData: healthData,
                waterIntakes: waterIntakes
            )
        }
    }
}

struct MacroRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 30)
            
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}

struct MealInfoRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.purple)
                .frame(width: 30)
            
            Text(text)
                .font(.body)
            
            Spacer()
        }
    }
}

#Preview {
    MealRecommendationDetailView(
        profile: nil,
        foodEntries: [],
        healthData: nil,
        waterIntakes: []
    )
}

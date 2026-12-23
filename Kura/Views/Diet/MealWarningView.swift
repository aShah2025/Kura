//
//  MealWarningView.swift
//  Kura
//

import SwiftUI

struct MealWarningView: View {
    let guidance: MealGuidance
    let onContinue: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        ZStack {
            // Backdrop
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    onCancel()
                }
            
            // Warning card
            VStack(spacing: 0) {
                // Header with icon and title
                VStack(spacing: 12) {
                    Image(systemName: guidance.severity.icon)
                        .font(.system(size: 50))
                        .foregroundColor(severityColor)
                    
                    Text(guidance.warningTitle)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 30)
                .padding(.horizontal, 20)
                
                // Nutrition Summary
                VStack(spacing: 16) {
                    HStack(spacing: 24) {
                        nutritionBadge(
                            label: "Cal",
                            value: "\(guidance.nutritionSummary.totalCalories)",
                            color: .primary
                        )
                        nutritionBadge(
                            label: "Protein",
                            value: "\(Int(guidance.nutritionSummary.totalProtein))g",
                            color: .blue
                        )
                        nutritionBadge(
                            label: "Carbs",
                            value: "\(Int(guidance.nutritionSummary.totalCarbs))g",
                            color: .orange
                        )
                        nutritionBadge(
                            label: "Fat",
                            value: "\(Int(guidance.nutritionSummary.totalFat))g",
                            color: .purple
                        )
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 20)
                .background(Color(.systemGray6))
                
                // Message
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(guidance.warningMessage)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if !guidance.alternatives.isEmpty {
                            Divider()
                            
                            Text("Healthier Alternatives:")
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(guidance.alternatives.prefix(3), id: \.self) { alternative in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("•")
                                            .foregroundColor(.green)
                                            .fontWeight(.bold)
                                        Text(alternative)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }
                        
                        Text(guidance.impactDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .italic()
                            .padding(.top, 8)
                    }
                    .padding(20)
                }
                .frame(maxHeight: 300)
                
                // Action buttons
                VStack(spacing: 12) {
                    Button(action: onContinue) {
                        HStack {
                            Image(systemName: "checkmark")
                            Text("I Understand, Continue")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(severityColor)
                        .cornerRadius(12)
                    }
                    
                    Button(action: onCancel) {
                        HStack {
                            Image(systemName: "arrow.left")
                            Text("Choose Different Food")
                        }
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                }
                .padding(20)
            }
            .frame(maxWidth: 500)
            .background(Color(.systemBackground))
            .cornerRadius(24)
            .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 30)
        }
    }
    
    private func nutritionBadge(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
    
    private var severityColor: Color {
        switch guidance.severity {
        case .info:
            return .blue
        case .caution:
            return .orange
        case .warning:
            return .red
        }
    }
}

// Preview
#Preview {
    MealWarningView(
        guidance: MealGuidance(
            shouldWarn: true,
            warningTitle: "⚠️ Exceeds Your Calorie Budget",
            warningMessage: "This meal contains **2,400 calories**, which is **120% over** your remaining daily budget of 1,000 calories.\n\nEating this will put you **1,400 calories over** your goal today.",
            severity: .warning,
            alternatives: [
                "🍕 2 slices of thin-crust veggie pizza (~400 cal)",
                "🥗 Grilled chicken salad with light dressing (~350 cal)",
                "🐔 Grilled chicken wrap (~400 cal)"
            ],
            nutritionSummary: NutritionSummary(
                totalCalories: 2400,
                totalProtein: 80,
                totalCarbs: 250,
                totalFat: 100,
                caloriesFromGoal: 1400,
                percentOfDailyGoal: 120
            ),
            impactDescription: "This represents 120% of your daily 2000 calorie goal."
        ),
        onContinue: {},
        onCancel: {}
    )
}

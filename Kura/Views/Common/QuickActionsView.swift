//
//  QuickActionsView.swift
//  Kura
//

import SwiftUI
import SwiftData

struct QuickActionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var activeFastingSessions: [FastingSession]
    @Query private var waterIntakes: [WaterIntake]
    @State private var showingFastingStart = false
    @State private var showingFoodCamera = false
    @State private var showingWaterLog = false
    @State private var selectedMealType: MealType = .breakfast
    
    private var suggestedMealType: MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11:
            return .breakfast
        case 11..<16:
            return .lunch
        case 16..<22:
            return .dinner
        default:
            return .snack
        }
    }
    
    init() {
        // Only fetch active fasting sessions
        _activeFastingSessions = Query()
    }
    
    private var activeSessionsFiltered: [FastingSession] {
        activeFastingSessions.filter { $0.status == .active || $0.status == .paused }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Quick Actions")
                .font(.headline)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                // Start/Resume Fasting
                QuickActionCard(
                    icon: activeSessionsFiltered.isEmpty ? "play.circle.fill" : "pause.circle.fill",
                    title: activeSessionsFiltered.isEmpty ? "Start Fast" : "Manage Fast",
                    subtitle: activeSessionsFiltered.isEmpty ? "Begin fasting" : "View progress",
                    color: .blue,
                    action: {
                        if activeSessionsFiltered.isEmpty {
                            showingFastingStart = true
                        } else {
                            // Navigate to active session
                        }
                    }
                )
                
                // Log Breakfast
                QuickActionCard(
                    icon: "sunrise.fill",
                    title: "Breakfast",
                    subtitle: suggestedMealType == .breakfast ? "Suggested" : "Log meal",
                    color: suggestedMealType == .breakfast ? .blue : .orange,
                    action: {
                        selectedMealType = .breakfast
                        showingFoodCamera = true
                    }
                )
                
                // Log Lunch
                QuickActionCard(
                    icon: "sun.max.fill",
                    title: "Lunch",
                    subtitle: suggestedMealType == .lunch ? "Suggested" : "Log meal",
                    color: suggestedMealType == .lunch ? .blue : .yellow,
                    action: {
                        selectedMealType = .lunch
                        showingFoodCamera = true
                    }
                )
                
                // Log Dinner
                QuickActionCard(
                    icon: "moon.fill",
                    title: "Dinner",
                    subtitle: suggestedMealType == .dinner ? "Suggested" : "Log meal",
                    color: suggestedMealType == .dinner ? .blue : .purple,
                    action: {
                        selectedMealType = .dinner
                        showingFoodCamera = true
                    }
                )
                
                // Log Snack
                QuickActionCard(
                    icon: "leaf.fill",
                    title: "Snack",
                    subtitle: suggestedMealType == .snack ? "Suggested" : "Log snack",
                    color: suggestedMealType == .snack ? .blue : .green,
                    action: {
                        selectedMealType = .snack
                        showingFoodCamera = true
                    }
                )
                
                // Water Reminder
                QuickActionCard(
                    icon: "drop.fill",
                    title: "Log Water",
                    subtitle: todayWaterIntake,
                    color: .cyan,
                    action: {
                        showingWaterLog = true
                    }
                )
            }
        }
        .sheet(isPresented: $showingFastingStart) {
            StartFastingView()
        }
        .sheet(isPresented: $showingFoodCamera) {
            NativeCameraView(selectedMealType: selectedMealType)
        }
        .sheet(isPresented: $showingWaterLog) {
            WaterLogSheet(onLog: { amount in
                logWater(amount: amount)
                showingWaterLog = false
            })
        }
    }
    
    private var todayWaterIntake: String {
        let today = Calendar.current.startOfDay(for: Date())
        let todayIntakes = waterIntakes.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
        let total = todayIntakes.reduce(0.0) { $0 + $1.amount }
        return String(format: "%.1fL today", total)
    }
    
    private func logWater(amount: Double) {
        // Quick water logging with haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        // Create water intake entry
        let waterEntry = WaterIntake(amount: amount)
        modelContext.insert(waterEntry)
        
        // Save context
        try? modelContext.save()
    }
}

struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                
                VStack(spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct WaterLogSheet: View {
    let onLog: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var customAmount = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.cyan)
                        
                        Text("Log Water Intake")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Select serving size or enter custom amount")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top)
                    
                    // Quick serving sizes
                    VStack(spacing: 16) {
                        Text("Quick Add")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        ForEach(WaterServingSize.allCases, id: \.self) { size in
                            Button(action: {
                                onLog(size.rawValue)
                            }) {
                                HStack {
                                    Image(systemName: size.icon)
                                        .font(.title2)
                                        .foregroundColor(.cyan)
                                        .frame(width: 40)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(size.displayName)
                                            .font(.body)
                                            .fontWeight(.medium)
                                            .foregroundColor(.primary)
                                        
                                        Text(size.displayML)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.cyan)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    
                    // Custom amount
                    VStack(spacing: 16) {
                        Text("Custom Amount")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        HStack(spacing: 12) {
                            TextField("Amount in liters", text: $customAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            Text("L")
                                .foregroundColor(.secondary)
                            
                            Button(action: {
                                if let amount = Double(customAmount), amount > 0 {
                                    onLog(amount)
                                }
                            }) {
                                Text("Add")
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color.cyan)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .disabled(Double(customAmount) == nil || Double(customAmount) ?? 0 <= 0)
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
        .presentationDetents([.medium])
    }
}

#Preview {
    QuickActionsView()
        .modelContainer(for: [FastingSession.self, WaterIntake.self])
        .padding()
}

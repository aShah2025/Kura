//
//  FitnessDashboardView.swift
//  Kura
//

import SwiftUI
import SwiftData

struct FitnessDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var healthKitManager = HealthKitManager.shared
    @StateObject private var stravaService = StravaService.shared
    
    @Query private var workouts: [WorkoutData]
    @Query private var dailyActivities: [DailyActivity]
    
    @State private var todaysActivity: DailyActivity?
    @State private var todaysWorkouts: [WorkoutData] = []
    @State private var isLoading = false
    @State private var showingHealthKitAuth = false
    @State private var showingStravaAuth = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Authorization Cards
                    if !healthKitManager.isAuthorized {
                        healthKitAuthCard
                    }
                    
                    if !stravaService.isConnected {
                        stravaAuthCard
                    }
                    
                    if healthKitManager.isAuthorized {
                        // Today's Summary
                        todaysSummaryCard
                        
                        // Activity Rings
                        activityRingsCard
                        
                        // Today's Workouts
                        if !todaysWorkouts.isEmpty {
                            todaysWorkoutsSection
                        }
                        
                        // Weekly Stats
                        weeklyStatsCard
                        
                        // Recent Workouts
                        recentWorkoutsSection
                    }
                    
                    if let error = errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .padding()
                    }
                }
                .padding()
            }
            .navigationTitle("Fitness")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: syncData) {
                        Image(systemName: "arrow.clockwise")
                            .rotationEffect(.degrees(isLoading ? 360 : 0))
                            .animation(isLoading ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: isLoading)
                    }
                    .disabled(isLoading)
                }
            }
        }
        .task {
            await loadData()
        }
    }
    
    // MARK: - Authorization Cards
    
    private var healthKitAuthCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 50))
                .foregroundColor(.red)
            
            Text("Connect Apple Health")
                .font(.headline)
                .fontWeight(.bold)
            
            Text("Track workouts, calories burned, heart rate, and activity from Apple Health and Apple Watch")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button(action: requestHealthKitAccess) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Enable Health Access")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    private var stravaAuthCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.run.circle.fill")
                .font(.system(size: 50))
                .foregroundColor(.orange)
            
            Text("Connect Strava")
                .font(.headline)
                .fontWeight(.bold)
            
            Text("Sync your Strava activities and workouts automatically")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button(action: connectStrava) {
                HStack {
                    Image(systemName: "link.circle.fill")
                    Text("Connect Strava")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.orange)
                .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    // MARK: - Today's Summary
    
    private var todaysSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundColor(.orange)
                Text("Today's Activity")
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if let activity = todaysActivity {
                HStack(spacing: 20) {
                    StatBubble(
                        icon: "flame.fill",
                        value: "\(Int(activity.activeCalories))",
                        label: "Active Cal",
                        color: .orange
                    )
                    
                    StatBubble(
                        icon: "figure.walk",
                        value: "\(activity.steps)",
                        label: "Steps",
                        color: .green
                    )
                    
                    StatBubble(
                        icon: "heart.fill",
                        value: activity.averageHeartRate != nil ? "\(Int(activity.averageHeartRate!))" : "--",
                        label: "Avg HR",
                        color: .red
                    )
                    
                    StatBubble(
                        icon: "figure.mixed.cardio",
                        value: "\(activity.exerciseMinutes)",
                        label: "Exercise",
                        color: .blue
                    )
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    // MARK: - Activity Rings
    
    private var activityRingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Activity Rings")
                .font(.headline)
                .fontWeight(.bold)
            
            if let activity = todaysActivity {
                HStack(spacing: 30) {
                    ActivityRing(
                        progress: Double(activity.activeCalories) / 600.0,
                        color: .red,
                        label: "Move",
                        value: "\(Int(activity.activeCalories))",
                        goal: "600"
                    )
                    
                    ActivityRing(
                        progress: Double(activity.exerciseMinutes) / 30.0,
                        color: .green,
                        label: "Exercise",
                        value: "\(activity.exerciseMinutes)",
                        goal: "30 min"
                    )
                    
                    ActivityRing(
                        progress: Double(activity.standHours) / 12.0,
                        color: .blue,
                        label: "Stand",
                        value: "\(activity.standHours)",
                        goal: "12 hrs"
                    )
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    // MARK: - Today's Workouts
    
    private var todaysWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Workouts")
                .font(.headline)
                .fontWeight(.bold)
            
            ForEach(todaysWorkouts, id: \.id) { workout in
                WorkoutCard(workout: workout)
            }
        }
    }
    
    // MARK: - Weekly Stats
    
    private var weeklyStatsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("This Week")
                .font(.headline)
                .fontWeight(.bold)
            
            let weekActivities = getWeekActivities()
            let totalCalories = weekActivities.reduce(0) { $0 + $1.activeCalories }
            let totalSteps = weekActivities.reduce(0) { $0 + $1.steps }
            let totalExercise = weekActivities.reduce(0) { $0 + $1.exerciseMinutes }
            let totalWorkouts = getWeekWorkouts().count
            
            HStack(spacing: 16) {
                WeekStat(icon: "flame.fill", value: "\(Int(totalCalories))", label: "Calories", color: .orange)
                WeekStat(icon: "figure.walk", value: "\(totalSteps)", label: "Steps", color: .green)
                WeekStat(icon: "timer", value: "\(totalExercise)m", label: "Exercise", color: .blue)
                WeekStat(icon: "dumbbell.fill", value: "\(totalWorkouts)", label: "Workouts", color: .purple)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    // MARK: - Recent Workouts
    
    private var recentWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Workouts")
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
                NavigationLink("See All") {
                    AllWorkoutsView()
                }
                .font(.subheadline)
            }
            
            ForEach(workouts.prefix(5), id: \.id) { workout in
                WorkoutCard(workout: workout)
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func loadData() async {
        guard healthKitManager.isAuthorized else { return }
        
        isLoading = true
        
        do {
            // Fetch today's activity
            let activity = try await healthKitManager.fetchDailyActivity(for: Date())
            await MainActor.run {
                todaysActivity = activity
            }
            
            // Save to SwiftData
            modelContext.insert(activity)
            
            // Fetch today's workouts
            let workouts = try await healthKitManager.fetchTodaysWorkouts()
            await MainActor.run {
                todaysWorkouts = workouts
            }
            
            // Save workouts
            for workout in workouts {
                modelContext.insert(workout)
            }
            
            try modelContext.save()
            
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
            }
        }
        
        isLoading = false
    }
    
    private func syncData() {
        Task {
            await loadData()
            
            // Sync Strava if connected
            if stravaService.isConnected {
                do {
                    let stravaWorkouts = try await stravaService.syncWithStrava()
                    for workout in stravaWorkouts {
                        modelContext.insert(workout)
                    }
                    try modelContext.save()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    private func requestHealthKitAccess() {
        Task {
            do {
                try await healthKitManager.requestAuthorization()
                await loadData()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func connectStrava() {
        guard let url = stravaService.getAuthorizationURL() else { return }
        // Open Strava authorization in browser
        #if os(iOS)
        UIApplication.shared.open(url)
        #endif
    }
    
    private func getWeekActivities() -> [DailyActivity] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        return dailyActivities.filter { $0.date >= weekAgo }
    }
    
    private func getWeekWorkouts() -> [WorkoutData] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        return workouts.filter { $0.startDate >= weekAgo }
    }
}

// MARK: - Supporting Views

struct StatBubble: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ActivityRing: View {
    let progress: Double
    let color: Color
    let label: String
    let value: String
    let goal: String
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 8)
                    .frame(width: 60, height: 60)
                
                Circle()
                    .trim(from: 0, to: min(progress, 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(-90))
                
                Text("\(Int(min(progress, 1.0) * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
            }
            
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
        }
    }
}

struct WeekStat: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
}

struct WorkoutCard: View {
    let workout: WorkoutData
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: workout.workoutType.icon)
                .font(.title2)
                .foregroundColor(workoutColor)
                .frame(width: 50, height: 50)
                .background(workoutColor.opacity(0.1))
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.workoutType.rawValue)
                    .font(.headline)
                
                HStack {
                    Label("\(Int(workout.caloriesBurned)) cal", systemImage: "flame.fill")
                    if let distance = workout.distanceFormatted {
                        Label(distance, systemImage: "location.fill")
                    }
                    Label(workout.durationFormatted, systemImage: "clock.fill")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(workout.startDate.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                
                Image(systemName: workout.source.icon)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var workoutColor: Color {
        switch workout.workoutType.color {
        case "blue": return .blue
        case "green": return .green
        case "red": return .red
        case "orange": return .orange
        case "purple": return .purple
        case "pink": return .pink
        case "cyan": return .cyan
        case "brown": return .brown
        case "indigo": return .indigo
        default: return .gray
        }
    }
}

struct AllWorkoutsView: View {
    @Query private var workouts: [WorkoutData]
    
    var body: some View {
        List(workouts, id: \.id) { workout in
            WorkoutCard(workout: workout)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .navigationTitle("All Workouts")
    }
}

#Preview {
    FitnessDashboardView()
        .modelContainer(for: [WorkoutData.self, DailyActivity.self])
}

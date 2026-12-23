//
//  HealthKitService.swift
//  Kura
//

import Foundation
import HealthKit
import SwiftData

class HealthKitService: ObservableObject {
    private let healthStore = HKHealthStore()
    
    @Published var isAuthorized = false
    @Published var todaySteps: Int = 0
    @Published var todayCaloriesBurned: Double = 0
    @Published var todayDistance: Double = 0
    @Published var todayExerciseMinutes: Int = 0
    @Published var todayActiveCalories: Double = 0
    @Published var todayRestingCalories: Double = 0
    @Published var averageHeartRate: Double?
    
    // Data types we want to read
    private let typesToRead: Set<HKObjectType> = [
        HKObjectType.quantityType(forIdentifier: .stepCount)!,
        HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
        HKObjectType.quantityType(forIdentifier: .basalEnergyBurned)!,
        HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
        HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
        HKObjectType.quantityType(forIdentifier: .heartRate)!,
        HKObjectType.quantityType(forIdentifier: .flightsClimbed)!,
        HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
        HKObjectType.workoutType()
    ]
    
    // Check if HealthKit is available
    var isHealthKitAvailable: Bool {
        return HKHealthStore.isHealthDataAvailable()
    }
    
    // Request authorization
    func requestAuthorization() async throws {
        guard isHealthKitAvailable else {
            throw HealthKitError.notAvailable
        }
        
        try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
        
        await MainActor.run {
            isAuthorized = true
        }
    }
    
    // MARK: - Fetch Today's Data
    
    func fetchTodayData() async {
        guard isAuthorized else { return }
        
        async let steps = fetchTodaySteps()
        async let activeCalories = fetchTodayActiveCalories()
        async let restingCalories = fetchTodayRestingCalories()
        async let distance = fetchTodayDistance()
        async let exerciseMinutes = fetchTodayExerciseMinutes()
        async let heartRate = fetchAverageHeartRate()
        
        let results = await (steps, activeCalories, restingCalories, distance, exerciseMinutes, heartRate)
        
        await MainActor.run {
            self.todaySteps = results.0
            self.todayActiveCalories = results.1
            self.todayRestingCalories = results.2
            self.todayCaloriesBurned = results.1 + results.2
            self.todayDistance = results.3
            self.todayExerciseMinutes = results.4
            self.averageHeartRate = results.5
        }
    }
    
    // MARK: - Individual Data Fetchers
    
    private func fetchTodaySteps() async -> Int {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            return 0
        }
        
        let value = await fetchTodaySum(for: stepType, unit: .count())
        return Int(value)
    }
    
    private func fetchTodayActiveCalories() async -> Double {
        guard let calorieType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else {
            return 0
        }
        
        return await fetchTodaySum(for: calorieType, unit: .kilocalorie())
    }
    
    private func fetchTodayRestingCalories() async -> Double {
        guard let calorieType = HKQuantityType.quantityType(forIdentifier: .basalEnergyBurned) else {
            return 0
        }
        
        return await fetchTodaySum(for: calorieType, unit: .kilocalorie())
    }
    
    private func fetchTodayDistance() async -> Double {
        guard let distanceType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning) else {
            return 0
        }
        
        let meters = await fetchTodaySum(for: distanceType, unit: .meter())
        return meters / 1000 // Convert to kilometers
    }
    
    private func fetchTodayExerciseMinutes() async -> Int {
        guard let exerciseType = HKQuantityType.quantityType(forIdentifier: .appleExerciseTime) else {
            return 0
        }
        
        let minutes = await fetchTodaySum(for: exerciseType, unit: .minute())
        return Int(minutes)
    }
    
    private func fetchAverageHeartRate() async -> Double? {
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            return nil
        }
        
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: heartRateType,
                                         quantitySamplePredicate: predicate,
                                         options: .discreteAverage) { _, result, _ in
                guard let result = result,
                      let average = result.averageQuantity() else {
                    continuation.resume(returning: nil)
                    return
                }
                
                let bpm = average.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: bpm)
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Helper Methods
    
    private func fetchTodaySum(for quantityType: HKQuantityType, unit: HKUnit) async -> Double {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType,
                                         quantitySamplePredicate: predicate,
                                         options: .cumulativeSum) { _, result, _ in
                guard let result = result, let sum = result.sumQuantity() else {
                    continuation.resume(returning: 0)
                    return
                }
                
                continuation.resume(returning: sum.doubleValue(for: unit))
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Save to SwiftData
    
    func syncToDailyActivity(modelContext: ModelContext) async {
        await fetchTodayData()
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Check if activity for today exists - fetch all and filter
        let descriptor = FetchDescriptor<DailyActivity>()
        
        do {
            let allActivities = try modelContext.fetch(descriptor)
            let existingActivities = allActivities.filter { activity in
                calendar.isDate(activity.date, inSameDayAs: today)
            }
            
            if let existingActivity = existingActivities.first {
                // Update existing
                await MainActor.run {
                    existingActivity.steps = todaySteps
                    existingActivity.activeCalories = todayActiveCalories
                    existingActivity.restingCalories = todayRestingCalories
                    existingActivity.distanceWalked = todayDistance * 1000 // Convert km to meters
                    existingActivity.exerciseMinutes = todayExerciseMinutes
                    existingActivity.averageHeartRate = averageHeartRate
                }
            } else {
                // Create new
                let newActivity = DailyActivity(
                    date: today,
                    steps: todaySteps,
                    activeCalories: todayActiveCalories,
                    restingCalories: todayRestingCalories,
                    distanceWalked: todayDistance * 1000,
                    exerciseMinutes: todayExerciseMinutes,
                    averageHeartRate: averageHeartRate
                )
                modelContext.insert(newActivity)
            }
            
            try modelContext.save()
        } catch {
            print("Error syncing to DailyActivity: \(error)")
        }
    }
    
    // MARK: - Fetch Historical Data
    
    func fetchLastMonthData() async -> [DailyHealthData] {
        guard isAuthorized else { return [] }
        
        let calendar = Calendar.current
        let now = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -30, to: now) else {
            return []
        }
        
        var dailyData: [DailyHealthData] = []
        
        // Fetch data for each day in the last 30 days
        for dayOffset in 0..<30 {
            guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: now) else { continue }
            let startOfDay = calendar.startOfDay(for: date)
            guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { continue }
            
            async let steps = fetchSum(for: .stepCount, start: startOfDay, end: endOfDay, unit: .count())
            async let activeCalories = fetchSum(for: .activeEnergyBurned, start: startOfDay, end: endOfDay, unit: .kilocalorie())
            async let restingCalories = fetchSum(for: .basalEnergyBurned, start: startOfDay, end: endOfDay, unit: .kilocalorie())
            async let distance = fetchSum(for: .distanceWalkingRunning, start: startOfDay, end: endOfDay, unit: .meter())
            async let exerciseMinutes = fetchSum(for: .appleExerciseTime, start: startOfDay, end: endOfDay, unit: .minute())
            
            let results = await (steps, activeCalories, restingCalories, distance, exerciseMinutes)
            
            let data = DailyHealthData(
                date: startOfDay,
                steps: Int(results.0),
                activeCalories: results.1,
                restingCalories: results.2,
                distance: results.3,
                exerciseMinutes: Int(results.4)
            )
            
            dailyData.append(data)
        }
        
        return dailyData.sorted { $0.date < $1.date }
    }
    
    private func fetchSum(for identifier: HKQuantityTypeIdentifier, start: Date, end: Date, unit: HKUnit) async -> Double {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: identifier) else {
            return 0
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType,
                                         quantitySamplePredicate: predicate,
                                         options: .cumulativeSum) { _, result, _ in
                guard let result = result, let sum = result.sumQuantity() else {
                    continuation.resume(returning: 0)
                    return
                }
                
                continuation.resume(returning: sum.doubleValue(for: unit))
            }
            
            healthStore.execute(query)
        }
    }
}

// MARK: - Supporting Types

struct DailyHealthData {
    let date: Date
    let steps: Int
    let activeCalories: Double
    let restingCalories: Double
    let distance: Double // in meters
    let exerciseMinutes: Int
    
    var totalCalories: Double {
        activeCalories + restingCalories
    }
}

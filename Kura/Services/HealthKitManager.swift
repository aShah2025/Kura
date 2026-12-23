//
//  HealthKitManager.swift
//  Kura
//

import Foundation
import HealthKit
import SwiftData

class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    
    private let healthStore = HKHealthStore()
    @Published var isAuthorized = false
    @Published var lastSyncDate: Date?
    
    private init() {}
    
    // MARK: - Authorization
    
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        
        let typesToRead: Set<HKObjectType> = [
            // Workouts
            HKObjectType.workoutType(),
            
            // Activity
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .basalEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .flightsClimbed)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.quantityType(forIdentifier: .appleStandTime)!,
            
            // Heart Rate
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .restingHeartRate)!,
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
            
            // Body Metrics
            HKObjectType.quantityType(forIdentifier: .bodyMass)!,
            HKObjectType.quantityType(forIdentifier: .bodyFatPercentage)!,
            HKObjectType.quantityType(forIdentifier: .leanBodyMass)!,
            
            // Sleep
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
            
            // Nutrition
            HKObjectType.quantityType(forIdentifier: .dietaryWater)!
        ]
        
        let typesToWrite: Set<HKSampleType> = [
            HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed)!,
            HKObjectType.quantityType(forIdentifier: .dietaryProtein)!,
            HKObjectType.quantityType(forIdentifier: .dietaryCarbohydrates)!,
            HKObjectType.quantityType(forIdentifier: .dietaryFatTotal)!,
            HKObjectType.quantityType(forIdentifier: .dietaryWater)!,
            HKObjectType.workoutType()
        ]
        
        try await healthStore.requestAuthorization(toShare: typesToWrite, read: typesToRead)
        
        await MainActor.run {
            self.isAuthorized = true
        }
    }
    
    // MARK: - Workouts
    
    func fetchWorkouts(startDate: Date, endDate: Date = Date()) async throws -> [WorkoutData] {
        let workoutType = HKObjectType.workoutType()
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: workoutType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, samples, error in
                
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let workouts = samples as? [HKWorkout] else {
                    continuation.resume(returning: [])
                    return
                }
                
                let workoutData = workouts.compactMap { workout -> WorkoutData? in
                    guard let type = self.mapWorkoutType(workout.workoutActivityType) else {
                        return nil
                    }
                    
                    let calories = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()) ?? 0
                    let distance = workout.totalDistance?.doubleValue(for: .meter())
                    
                    // Fetch heart rate data for this workout
                    var avgHR: Double? = nil
                    var maxHR: Double? = nil
                    
                    if let heartRateStats = workout.statistics(for: HKQuantityType.quantityType(forIdentifier: .heartRate)!) {
                        avgHR = heartRateStats.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                        maxHR = heartRateStats.maximumQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                    }
                    
                    let source: WorkoutSource = workout.sourceRevision.source.name.contains("Watch") ? .appleWatch : .appleHealth
                    
                    return WorkoutData(
                        workoutType: type,
                        startDate: workout.startDate,
                        endDate: workout.endDate,
                        caloriesBurned: calories,
                        distance: distance,
                        averageHeartRate: avgHR,
                        maxHeartRate: maxHR,
                        source: source
                    )
                }
                
                continuation.resume(returning: workoutData)
            }
            
            self.healthStore.execute(query)
        }
    }
    
    func fetchTodaysWorkouts() async throws -> [WorkoutData] {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        return try await fetchWorkouts(startDate: startOfDay)
    }
    
    // MARK: - Daily Activity
    
    func fetchDailyActivity(for date: Date) async throws -> DailyActivity {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        
        async let steps = fetchSteps(startDate: startOfDay, endDate: endOfDay)
        async let activeCalories = fetchActiveCalories(startDate: startOfDay, endDate: endOfDay)
        async let restingCalories = fetchRestingCalories(startDate: startOfDay, endDate: endOfDay)
        async let distance = fetchDistance(startDate: startOfDay, endDate: endOfDay)
        async let flights = fetchFlightsClimbed(startDate: startOfDay, endDate: endOfDay)
        async let exerciseMinutes = fetchExerciseMinutes(startDate: startOfDay, endDate: endOfDay)
        async let standHours = fetchStandHours(startDate: startOfDay, endDate: endOfDay)
        async let avgHeartRate = fetchAverageHeartRate(startDate: startOfDay, endDate: endOfDay)
        async let restingHR = fetchRestingHeartRate(for: date)
        
        return try await DailyActivity(
            date: date,
            steps: steps,
            activeCalories: activeCalories,
            restingCalories: restingCalories,
            distanceWalked: distance,
            flightsClimbed: flights,
            exerciseMinutes: exerciseMinutes,
            standHours: standHours,
            averageHeartRate: avgHeartRate,
            restingHeartRate: restingHR
        )
    }
    
    // MARK: - Private Helpers
    
    private func fetchQuantity(type: HKQuantityTypeIdentifier, startDate: Date, endDate: Date, unit: HKUnit) async throws -> Double {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: type) else {
            throw HealthKitError.invalidType
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let value = statistics?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            
            self.healthStore.execute(query)
        }
    }
    
    private func fetchSteps(startDate: Date, endDate: Date) async throws -> Int {
        let value = try await fetchQuantity(type: .stepCount, startDate: startDate, endDate: endDate, unit: .count())
        return Int(value)
    }
    
    private func fetchActiveCalories(startDate: Date, endDate: Date) async throws -> Double {
        return try await fetchQuantity(type: .activeEnergyBurned, startDate: startDate, endDate: endDate, unit: .kilocalorie())
    }
    
    private func fetchRestingCalories(startDate: Date, endDate: Date) async throws -> Double {
        return try await fetchQuantity(type: .basalEnergyBurned, startDate: startDate, endDate: endDate, unit: .kilocalorie())
    }
    
    private func fetchDistance(startDate: Date, endDate: Date) async throws -> Double {
        return try await fetchQuantity(type: .distanceWalkingRunning, startDate: startDate, endDate: endDate, unit: .meter())
    }
    
    private func fetchFlightsClimbed(startDate: Date, endDate: Date) async throws -> Int {
        let value = try await fetchQuantity(type: .flightsClimbed, startDate: startDate, endDate: endDate, unit: .count())
        return Int(value)
    }
    
    private func fetchExerciseMinutes(startDate: Date, endDate: Date) async throws -> Int {
        let value = try await fetchQuantity(type: .appleExerciseTime, startDate: startDate, endDate: endDate, unit: .minute())
        return Int(value)
    }
    
    private func fetchStandHours(startDate: Date, endDate: Date) async throws -> Int {
        let value = try await fetchQuantity(type: .appleStandTime, startDate: startDate, endDate: endDate, unit: .hour())
        return Int(value)
    }
    
    private func fetchAverageHeartRate(startDate: Date, endDate: Date) async throws -> Double? {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            return nil
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: hrType, quantitySamplePredicate: predicate, options: .discreteAverage) { _, statistics, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let value = statistics?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: value)
            }
            
            self.healthStore.execute(query)
        }
    }
    
    private func fetchRestingHeartRate(for date: Date) async throws -> Double? {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else {
            return nil
        }
        
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: endOfDay, options: .strictStartDate)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: hrType, quantitySamplePredicate: predicate, options: .discreteAverage) { _, statistics, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let value = statistics?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: value)
            }
            
            self.healthStore.execute(query)
        }
    }
    
    // MARK: - Workout Type Mapping
    
    private func mapWorkoutType(_ hkType: HKWorkoutActivityType) -> WorkoutType? {
        switch hkType {
        case .running: return .running
        case .walking: return .walking
        case .cycling: return .cycling
        case .swimming: return .swimming
        case .hiking: return .hiking
        case .yoga: return .yoga
        case .traditionalStrengthTraining, .functionalStrengthTraining: return .strength
        case .highIntensityIntervalTraining: return .hiit
        case .crossTraining: return .crossfit
        case .basketball: return .basketball
        case .soccer: return .soccer
        case .tennis: return .tennis
        case .dance: return .dance
        case .rowing: return .rowing
        case .elliptical: return .elliptical
        case .stairClimbing: return .stairs
        default: return .other
        }
    }
    
    // MARK: - Write to HealthKit
    
    func saveNutritionToHealthKit(calories: Int, protein: Double, carbs: Double, fat: Double, date: Date = Date()) async throws {
        let caloriesType = HKQuantityType.quantityType(forIdentifier: .dietaryEnergyConsumed)!
        let proteinType = HKQuantityType.quantityType(forIdentifier: .dietaryProtein)!
        let carbsType = HKQuantityType.quantityType(forIdentifier: .dietaryCarbohydrates)!
        let fatType = HKQuantityType.quantityType(forIdentifier: .dietaryFatTotal)!
        
        let caloriesSample = HKQuantitySample(type: caloriesType, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: Double(calories)), start: date, end: date)
        let proteinSample = HKQuantitySample(type: proteinType, quantity: HKQuantity(unit: .gram(), doubleValue: protein), start: date, end: date)
        let carbsSample = HKQuantitySample(type: carbsType, quantity: HKQuantity(unit: .gram(), doubleValue: carbs), start: date, end: date)
        let fatSample = HKQuantitySample(type: fatType, quantity: HKQuantity(unit: .gram(), doubleValue: fat), start: date, end: date)
        
        try await healthStore.save([caloriesSample, proteinSample, carbsSample, fatSample])
    }
}

enum HealthKitError: LocalizedError {
    case notAvailable
    case invalidType
    case authorizationFailed
    
    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "HealthKit is not available on this device"
        case .invalidType:
            return "Invalid HealthKit data type"
        case .authorizationFailed:
            return "Failed to authorize HealthKit access"
        }
    }
}

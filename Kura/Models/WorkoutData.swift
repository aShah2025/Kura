//
//  WorkoutData.swift
//  Kura
//

import Foundation
import SwiftData

@Model
final class WorkoutData {
    var id: UUID
    var workoutType: WorkoutType
    var startDate: Date
    var endDate: Date
    var duration: TimeInterval // in seconds
    var caloriesBurned: Double
    var distance: Double? // in meters
    var averageHeartRate: Double?
    var maxHeartRate: Double?
    var source: WorkoutSource
    var stravaId: String?
    var notes: String
    var isManual: Bool
    
    init(
        workoutType: WorkoutType,
        startDate: Date,
        endDate: Date,
        caloriesBurned: Double,
        distance: Double? = nil,
        averageHeartRate: Double? = nil,
        maxHeartRate: Double? = nil,
        source: WorkoutSource = .appleHealth,
        stravaId: String? = nil,
        notes: String = "",
        isManual: Bool = false
    ) {
        self.id = UUID()
        self.workoutType = workoutType
        self.startDate = startDate
        self.endDate = endDate
        self.duration = endDate.timeIntervalSince(startDate)
        self.caloriesBurned = caloriesBurned
        self.distance = distance
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
        self.source = source
        self.stravaId = stravaId
        self.notes = notes
        self.isManual = isManual
    }
    
    var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%dm %ds", minutes, seconds)
        } else {
            return String(format: "%ds", seconds)
        }
    }
    
    var distanceFormatted: String? {
        guard let distance = distance else { return nil }
        let km = distance / 1000
        return String(format: "%.2f km", km)
    }
    
    var pace: String? {
        guard let distance = distance, distance > 0 else { return nil }
        let minutesPerKm = (duration / 60) / (distance / 1000)
        let minutes = Int(minutesPerKm)
        let seconds = Int((minutesPerKm - Double(minutes)) * 60)
        return String(format: "%d:%02d /km", minutes, seconds)
    }
}

enum WorkoutType: String, CaseIterable, Codable {
    case running = "Running"
    case walking = "Walking"
    case cycling = "Cycling"
    case swimming = "Swimming"
    case hiking = "Hiking"
    case yoga = "Yoga"
    case strength = "Strength Training"
    case hiit = "HIIT"
    case crossfit = "CrossFit"
    case basketball = "Basketball"
    case soccer = "Soccer"
    case tennis = "Tennis"
    case dance = "Dance"
    case rowing = "Rowing"
    case elliptical = "Elliptical"
    case stairs = "Stair Climbing"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .running: return "figure.run"
        case .walking: return "figure.walk"
        case .cycling: return "figure.outdoor.cycle"
        case .swimming: return "figure.pool.swim"
        case .hiking: return "figure.hiking"
        case .yoga: return "figure.yoga"
        case .strength: return "dumbbell.fill"
        case .hiit: return "flame.fill"
        case .crossfit: return "figure.strengthtraining.traditional"
        case .basketball: return "basketball.fill"
        case .soccer: return "soccerball"
        case .tennis: return "tennisball.fill"
        case .dance: return "figure.dance"
        case .rowing: return "figure.rower"
        case .elliptical: return "figure.elliptical"
        case .stairs: return "figure.stairs"
        case .other: return "figure.mixed.cardio"
        }
    }
    
    var color: String {
        switch self {
        case .running, .walking: return "blue"
        case .cycling: return "green"
        case .swimming: return "cyan"
        case .hiking: return "brown"
        case .yoga: return "purple"
        case .strength, .hiit, .crossfit: return "red"
        case .basketball, .soccer, .tennis: return "orange"
        case .dance: return "pink"
        case .rowing, .elliptical, .stairs: return "indigo"
        case .other: return "gray"
        }
    }
}

enum WorkoutSource: String, Codable {
    case appleHealth = "Apple Health"
    case appleWatch = "Apple Watch"
    case strava = "Strava"
    case manual = "Manual Entry"
    
    var icon: String {
        switch self {
        case .appleHealth: return "heart.circle.fill"
        case .appleWatch: return "applewatch"
        case .strava: return "figure.run.circle.fill"
        case .manual: return "pencil.circle.fill"
        }
    }
}

@Model
final class DailyActivity {
    var id: UUID
    var date: Date
    var steps: Int
    var activeCalories: Double
    var restingCalories: Double
    var distanceWalked: Double // in meters
    var flightsClimbed: Int
    var exerciseMinutes: Int
    var standHours: Int
    var averageHeartRate: Double?
    var restingHeartRate: Double?
    
    init(
        date: Date,
        steps: Int = 0,
        activeCalories: Double = 0,
        restingCalories: Double = 0,
        distanceWalked: Double = 0,
        flightsClimbed: Int = 0,
        exerciseMinutes: Int = 0,
        standHours: Int = 0,
        averageHeartRate: Double? = nil,
        restingHeartRate: Double? = nil
    ) {
        self.id = UUID()
        self.date = date
        self.steps = steps
        self.activeCalories = activeCalories
        self.restingCalories = restingCalories
        self.distanceWalked = distanceWalked
        self.flightsClimbed = flightsClimbed
        self.exerciseMinutes = exerciseMinutes
        self.standHours = standHours
        self.averageHeartRate = averageHeartRate
        self.restingHeartRate = restingHeartRate
    }
    
    var totalCalories: Double {
        activeCalories + restingCalories
    }
    
    var distanceFormatted: String {
        let km = distanceWalked / 1000
        return String(format: "%.2f km", km)
    }
}

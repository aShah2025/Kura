//
//  WaterIntake.swift
//  Kura
//

import Foundation
import SwiftData

@Model
final class WaterIntake {
    var id: UUID
    var date: Date
    var amount: Double // in liters
    var timestamp: Date
    var notes: String
    
    init(amount: Double, date: Date = Date(), notes: String = "") {
        self.id = UUID()
        self.date = Calendar.current.startOfDay(for: date)
        self.amount = amount
        self.timestamp = Date()
        self.notes = notes
    }
    
    var amountInML: Int {
        Int(amount * 1000)
    }
    
    var amountInOz: Double {
        amount * 33.814
    }
}

// Common water serving sizes
enum WaterServingSize: Double, CaseIterable {
    case small = 0.25    // 250ml / 8oz glass
    case medium = 0.5    // 500ml / 16oz bottle
    case large = 1.0     // 1L / 32oz bottle
    
    var displayName: String {
        switch self {
        case .small: return "Small Glass (250ml)"
        case .medium: return "Bottle (500ml)"
        case .large: return "Large Bottle (1L)"
        }
    }
    
    var icon: String {
        switch self {
        case .small: return "drop"
        case .medium: return "drop.fill"
        case .large: return "drop.triangle.fill"
        }
    }
    
    var displayML: String {
        "\(Int(self.rawValue * 1000))ml"
    }
}

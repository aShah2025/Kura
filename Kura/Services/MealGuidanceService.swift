//
//  MealGuidanceService.swift
//  Kura
//

import Foundation
import SwiftData

struct MealGuidance {
    let shouldWarn: Bool
    let warningTitle: String
    let warningMessage: String
    let severity: WarningSeverity
    let alternatives: [String]
    let nutritionSummary: NutritionSummary
    let impactDescription: String
}

struct NutritionSummary {
    let totalCalories: Int
    let totalProtein: Double
    let totalCarbs: Double
    let totalFat: Double
    let caloriesFromGoal: Int // Negative if under, positive if over
    let percentOfDailyGoal: Int
}

enum WarningSeverity {
    case info      // Helpful tip
    case caution   // Moderate concern
    case warning   // Strong concern
    
    var color: String {
        switch self {
        case .info: return "blue"
        case .caution: return "orange"
        case .warning: return "red"
        }
    }
    
    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .warning: return "exclamationmark.octagon.fill"
        }
    }
}

class MealGuidanceService {
    static let shared = MealGuidanceService()
    
    private init() {}
    
    // Analyze scanned foods and provide guidance
    func analyzeMeal(
        foods: [RecognizedFood],
        mealType: MealType,
        dailyCalorieGoal: Int,
        currentCaloriesConsumed: Int,
        timeOfDay: Date = Date()
    ) -> MealGuidance? {
        // Calculate total nutrition from all scanned foods
        let totalCalories = foods.reduce(0) { $0 + $1.calories }
        let totalProtein = foods.reduce(0.0) { $0 + $1.protein }
        let totalCarbs = foods.reduce(0.0) { $0 + $1.carbs }
        let totalFat = foods.reduce(0.0) { $0 + $1.fat }
        
        let remainingCalories = dailyCalorieGoal - currentCaloriesConsumed
        let caloriesAfterMeal = totalCalories - remainingCalories
        let percentOfDaily = (totalCalories * 100) / dailyCalorieGoal
        
        let summary = NutritionSummary(
            totalCalories: totalCalories,
            totalProtein: totalProtein,
            totalCarbs: totalCarbs,
            totalFat: totalFat,
            caloriesFromGoal: caloriesAfterMeal,
            percentOfDailyGoal: percentOfDaily
        )
        
        // Check for various warning conditions
        if let warning = checkExcessiveQuantity(foods: foods, summary: summary, remainingCalories: remainingCalories, mealType: mealType, dailyGoal: dailyCalorieGoal) {
            return warning
        }
        
        if let warning = checkMealTiming(foods: foods, summary: summary, mealType: mealType, timeOfDay: timeOfDay, remainingCalories: remainingCalories) {
            return warning
        }
        
        if let warning = checkMacroBalance(foods: foods, summary: summary, remainingCalories: remainingCalories) {
            return warning
        }
        
        // No warnings needed
        return nil
    }
    
    // Check if quantity is excessive (e.g., 20 slices of pizza)
    private func checkExcessiveQuantity(
        foods: [RecognizedFood],
        summary: NutritionSummary,
        remainingCalories: Int,
        mealType: MealType,
        dailyGoal: Int
    ) -> MealGuidance? {
        // Check if meal exceeds remaining calories by 50% or more
        if summary.caloriesFromGoal > Int(Double(remainingCalories) * 0.5) && summary.totalCalories > 800 {
            let percentOver = Int((Double(summary.totalCalories) / Double(remainingCalories)) * 100) - 100
            
            return MealGuidance(
                shouldWarn: true,
                warningTitle: "⚠️ Exceeds Your Calorie Budget",
                warningMessage: "This meal contains **\(summary.totalCalories) calories**, which is **\(percentOver)% over** your remaining daily budget of \(remainingCalories) calories.\n\nEating this will put you **\(summary.caloriesFromGoal) calories over** your goal today.",
                severity: .warning,
                alternatives: getHealthierAlternatives(for: foods, mealType: mealType, targetCalories: remainingCalories),
                nutritionSummary: summary,
                impactDescription: "This represents \(summary.percentOfDailyGoal)% of your daily \(dailyGoal) calorie goal."
            )
        }
        
        // Check if any single food item has excessive quantity
        for food in foods {
            if isExcessiveQuantity(food: food) {
                return MealGuidance(
                    shouldWarn: true,
                    warningTitle: "🤔 That's A Lot!",
                    warningMessage: "**\(Int(food.quantity)) \(food.unit)** of \(food.name) seems like a very large portion. Are you sure?\n\nThis meal contains **\(summary.totalCalories) calories**.",
                    severity: .caution,
                    alternatives: getHealthierAlternatives(for: foods, mealType: mealType, targetCalories: remainingCalories),
                    nutritionSummary: summary,
                    impactDescription: "Consider reducing the portion size or choosing a lighter alternative."
                )
            }
        }
        
        return nil
    }
    
    // Check if meal timing is appropriate
    private func checkMealTiming(
        foods: [RecognizedFood],
        summary: NutritionSummary,
        mealType: MealType,
        timeOfDay: Date,
        remainingCalories: Int
    ) -> MealGuidance? {
        let hour = Calendar.current.component(.hour, from: timeOfDay)
        
        // Late night heavy meal (after 9 PM)
        if hour >= 21 && summary.totalCalories > 600 {
            return MealGuidance(
                shouldWarn: true,
                warningTitle: "🌙 Late Night Heavy Meal",
                warningMessage: "It's \(formatHour(hour)) and this meal has **\(summary.totalCalories) calories**. Late night heavy meals can affect sleep quality and digestion.\n\nYour body's metabolism slows down in the evening.",
                severity: .caution,
                alternatives: getLateNightAlternatives(),
                nutritionSummary: summary,
                impactDescription: "Consider a lighter meal under 400 calories for better sleep."
            )
        }
        
        // Very high calorie breakfast (over 800 calories)
        if mealType == .breakfast && summary.totalCalories > 800 {
            return MealGuidance(
                shouldWarn: true,
                warningTitle: "🍳 Heavy Breakfast",
                warningMessage: "This breakfast contains **\(summary.totalCalories) calories**, which might make you feel sluggish.\n\nA balanced breakfast is typically 400-600 calories.",
                severity: .info,
                alternatives: getBalancedBreakfastAlternatives(),
                nutritionSummary: summary,
                impactDescription: "You'll have \(remainingCalories - summary.totalCalories) calories left for the rest of the day."
            )
        }
        
        return nil
    }
    
    // Check macro balance
    private func checkMacroBalance(
        foods: [RecognizedFood],
        summary: NutritionSummary,
        remainingCalories: Int
    ) -> MealGuidance? {
        // Check if meal is very low protein (less than 10g for meals over 400 cal)
        if summary.totalCalories > 400 && summary.totalProtein < 10 {
            return MealGuidance(
                shouldWarn: true,
                warningTitle: "💪 Low Protein Content",
                warningMessage: "This \(summary.totalCalories)-calorie meal only has **\(Int(summary.totalProtein))g of protein**. Adding protein helps with satiety and muscle maintenance.\n\nAim for at least 20-30g of protein per meal.",
                severity: .info,
                alternatives: getProteinBoostAlternatives(for: foods),
                nutritionSummary: summary,
                impactDescription: "Add a protein source to make this meal more balanced."
            )
        }
        
        // Check if meal is very high in fat (over 60% of calories from fat)
        let fatCalories = summary.totalFat * 9 // 9 calories per gram of fat
        let fatPercentage = (fatCalories / Double(summary.totalCalories)) * 100
        
        if fatPercentage > 60 && summary.totalCalories > 500 {
            return MealGuidance(
                shouldWarn: true,
                warningTitle: "🧈 High Fat Content",
                warningMessage: "This meal gets **\(Int(fatPercentage))%** of its calories from fat (\(Int(summary.totalFat))g).\n\nWhile healthy fats are important, very high fat meals can be harder to digest.",
                severity: .info,
                alternatives: getLowerFatAlternatives(for: foods),
                nutritionSummary: summary,
                impactDescription: "Consider balancing with more vegetables and lean proteins."
            )
        }
        
        return nil
    }
    
    // Helper: Check if quantity is excessive
    private func isExcessiveQuantity(food: RecognizedFood) -> Bool {
        let name = food.name.lowercased()
        
        // Pizza slices
        if (name.contains("pizza") || name.contains("slice")) && food.quantity >= 6 {
            return true
        }
        
        // Burgers
        if (name.contains("burger") || name.contains("sandwich")) && food.quantity >= 3 {
            return true
        }
        
        // Donuts, pastries
        if (name.contains("donut") || name.contains("pastry") || name.contains("cookie")) && food.quantity >= 5 {
            return true
        }
        
        // Fried items
        if (name.contains("fried") || name.contains("fries")) && food.quantity >= 3 {
            return true
        }
        
        return false
    }
    
    // Helper: Format hour for display
    private func formatHour(_ hour: Int) -> String {
        let period = hour >= 12 ? "PM" : "AM"
        let displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour)
        return "\(displayHour) \(period)"
    }
    
    // Get healthier alternatives
    private func getHealthierAlternatives(for foods: [RecognizedFood], mealType: MealType, targetCalories: Int) -> [String] {
        var alternatives: [String] = []
        
        let foodNames = foods.map { $0.name.lowercased() }
        
        // Pizza alternatives
        if foodNames.contains(where: { $0.contains("pizza") }) {
            alternatives.append("🍕 2 slices of thin-crust veggie pizza (~400 cal)")
            alternatives.append("🥗 Grilled chicken salad with light dressing (~350 cal)")
        }
        
        // Burger alternatives
        if foodNames.contains(where: { $0.contains("burger") }) {
            alternatives.append("🍔 Turkey burger with salad (~450 cal)")
            alternatives.append("🐔 Grilled chicken wrap (~400 cal)")
        }
        
        // General alternatives based on meal type
        switch mealType {
        case .breakfast:
            alternatives.append("🥚 2 eggs with whole wheat toast and avocado (~350 cal)")
            alternatives.append("🥣 Greek yogurt with berries and granola (~300 cal)")
            alternatives.append("🍌 Banana with peanut butter and oatmeal (~400 cal)")
        case .lunch, .dinner:
            alternatives.append("🐟 Grilled salmon with quinoa and vegetables (~500 cal)")
            alternatives.append("🍗 Chicken breast with brown rice and broccoli (~450 cal)")
            alternatives.append("🥙 Mediterranean bowl with falafel and hummus (~400 cal)")
        case .snack:
            alternatives.append("🥜 Handful of almonds and an apple (~200 cal)")
            alternatives.append("🧀 String cheese with whole grain crackers (~150 cal)")
            alternatives.append("🥕 Veggies with hummus (~100 cal)")
        case .other:
            alternatives.append("🥗 Mixed green salad with grilled protein (~350 cal)")
        }
        
        // If no specific alternatives found, add generic ones
        if alternatives.isEmpty {
            alternatives = [
                "🥗 Large salad with grilled chicken (~400 cal)",
                "🍲 Vegetable soup with whole grain bread (~350 cal)",
                "🥙 Whole wheat wrap with lean protein (~450 cal)"
            ]
        }
        
        return alternatives
    }
    
    private func getLateNightAlternatives() -> [String] {
        return [
            "🥣 Greek yogurt with berries (~150 cal)",
            "🍌 Banana with almond butter (~200 cal)",
            "🥛 Warm milk with honey (~120 cal)",
            "🥕 Veggie sticks with hummus (~100 cal)",
            "🍎 Apple slices with cheese (~150 cal)"
        ]
    }
    
    private func getBalancedBreakfastAlternatives() -> [String] {
        return [
            "🥚 Veggie omelet with whole wheat toast (~400 cal)",
            "🥣 Oatmeal with banana and nuts (~350 cal)",
            "🥑 Avocado toast with poached egg (~450 cal)",
            "🥤 Protein smoothie with fruits (~350 cal)",
            "🧇 Whole grain waffle with Greek yogurt and berries (~400 cal)"
        ]
    }
    
    private func getProteinBoostAlternatives(for foods: [RecognizedFood]) -> [String] {
        return [
            "➕ Add grilled chicken breast (+25g protein, ~150 cal)",
            "➕ Add hard-boiled eggs (+12g protein per egg, ~70 cal)",
            "➕ Add Greek yogurt side (+15g protein, ~100 cal)",
            "➕ Add a protein shake (+20g protein, ~150 cal)",
            "➕ Top with nuts or seeds (+6g protein, ~160 cal)"
        ]
    }
    
    private func getLowerFatAlternatives(for foods: [RecognizedFood]) -> [String] {
        return [
            "🥗 Grilled (not fried) version of your meal",
            "🍗 Lean protein with steamed vegetables",
            "🍲 Soup-based meals with vegetables",
            "🐟 Baked fish with quinoa and greens",
            "🥙 Whole grain wrap with lean turkey"
        ]
    }
}

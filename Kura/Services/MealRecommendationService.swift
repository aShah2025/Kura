//
//  MealRecommendationService.swift
//  Kura
//

import Foundation
import SwiftData

class MealRecommendationService: ObservableObject {
    @Published var recommendation: MealRecommendation?
    @Published var isLoading = false
    @Published var error: String?
    
    private let apiKey: String
    private let endpoint = "https://api.openai.com/v1/chat/completions"
    
    init(apiKey: String = APIConfig.openAIAPIKey) {
        self.apiKey = apiKey
    }
    
    func generateRecommendation(
        userProfile: UserProfile?,
        recentFoodEntries: [FoodEntry],
        healthData: DailyHealthData?,
        waterIntakes: [WaterIntake]
    ) async {
        await MainActor.run {
            isLoading = true
            error = nil
        }
        
        // Build context from user data
        let context = buildContext(
            profile: userProfile,
            foodEntries: recentFoodEntries,
            healthData: healthData,
            waterIntakes: waterIntakes
        )
        
        // Generate recommendation using GPT
        do {
            let result = try await callGPT(with: context)
            await MainActor.run {
                self.recommendation = result
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    private func buildContext(
        profile: UserProfile?,
        foodEntries: [FoodEntry],
        healthData: DailyHealthData?,
        waterIntakes: [WaterIntake]
    ) -> String {
        var context = "Generate personalized meal recommendations based on the following data:\n\n"
        
        // User profile
        if let profile = profile {
            context += "USER PROFILE:\n"
            context += "- Name: \(profile.name)\n"
            if let age = profile.age {
                context += "- Age: \(age)\n"
            }
            if let gender = profile.gender {
                context += "- Gender: \(gender.rawValue)\n"
            }
            context += "- Activity Level: \(profile.activityLevel.rawValue)\n"
            context += "- Daily Calorie Goal: \(profile.dailyCalorieGoal) kcal\n"
            context += "- Daily Water Goal: \(profile.dailyWaterGoal) L\n"
            
            if !profile.foodRestrictions.isEmpty {
                context += "- Food Restrictions: \(profile.foodRestrictions.joined(separator: ", "))\n"
            }
            
            if !profile.preferredDietTypes.isEmpty {
                context += "- Diet Preferences: \(profile.preferredDietTypes.map { $0.rawValue }.joined(separator: ", "))\n"
            }
            context += "\n"
        }
        
        // Recent eating patterns (last 7 days)
        if !foodEntries.isEmpty {
            context += "RECENT EATING PATTERNS (Last 7 days):\n"
            
            let totalCalories = foodEntries.reduce(0.0) { $0 + Double($1.calories) }
            let avgCalories = totalCalories / 7
            
            let totalProtein = foodEntries.reduce(0.0) { $0 + $1.protein }
            let avgProtein = totalProtein / 7
            
            let totalCarbs = foodEntries.reduce(0.0) { $0 + $1.carbs }
            let avgCarbs = totalCarbs / 7
            
            let totalFat = foodEntries.reduce(0.0) { $0 + $1.fat }
            let avgFat = totalFat / 7
            
            context += "- Average daily calories: \(Int(avgCalories)) kcal\n"
            context += "- Average protein: \(Int(avgProtein))g\n"
            context += "- Average carbs: \(Int(avgCarbs))g\n"
            context += "- Average fat: \(Int(avgFat))g\n"
            
            // Common foods
            let foodNames = foodEntries.map { $0.name }
            let frequentFoods = Dictionary(grouping: foodNames, by: { $0 })
                .mapValues { $0.count }
                .sorted { $0.value > $1.value }
                .prefix(5)
            
            if !frequentFoods.isEmpty {
                context += "- Frequently eaten: \(frequentFoods.map { "\($0.key) (\($0.value)x)" }.joined(separator: ", "))\n"
            }
            context += "\n"
        }
        
        // Today's activity
        if let healthData = healthData {
            context += "TODAY'S ACTIVITY:\n"
            context += "- Steps: \(healthData.steps)\n"
            context += "- Calories burned: \(Int(healthData.totalCalories)) kcal\n"
            context += "- Exercise: \(healthData.exerciseMinutes) minutes\n"
            context += "\n"
        }
        
        // Water intake
        if !waterIntakes.isEmpty {
            let totalWater = waterIntakes.reduce(0.0) { $0 + $1.amount }
            context += "TODAY'S WATER INTAKE: \(String(format: "%.1f", totalWater))L\n\n"
        }
        
        context += """
        Based on this data, provide:
        1. A personalized meal recommendation for today
        2. Specific food suggestions (3-4 options)
        3. Brief reasoning (2-3 sentences) explaining why these foods are good choices
        4. Macro breakdown estimate
        
        Format as JSON:
        {
            "title": "...",
            "foods": ["food1", "food2", "food3"],
            "reasoning": "...",
            "estimatedCalories": 500,
            "estimatedProtein": 30,
            "estimatedCarbs": 50,
            "estimatedFat": 15
        }
        """
        
        return context
    }
    
    private func callGPT(with context: String) async throws -> MealRecommendation {
        guard let url = URL(string: endpoint) else {
            throw MealRecommendationError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "model": "gpt-4",
            "messages": [
                [
                    "role": "system",
                    "content": "You are a professional nutritionist providing personalized meal recommendations. Always respond with valid JSON."
                ],
                [
                    "role": "user",
                    "content": context
                ]
            ],
            "temperature": 0.7,
            "max_tokens": 500
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw MealRecommendationError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw MealRecommendationError.serverError(httpResponse.statusCode)
        }
        
        // Parse OpenAI response
        let gptResponse = try JSONDecoder().decode(GPTResponse.self, from: data)
        
        guard let content = gptResponse.choices.first?.message.content else {
            throw MealRecommendationError.noContent
        }
        
        // Extract JSON from response
        let jsonString = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw MealRecommendationError.invalidJSON
        }
        
        let recommendation = try JSONDecoder().decode(MealRecommendation.self, from: jsonData)
        return recommendation
    }
}

// MARK: - Models

struct MealRecommendation: Codable {
    let title: String
    let foods: [String]
    let reasoning: String
    let estimatedCalories: Int
    let estimatedProtein: Int
    let estimatedCarbs: Int
    let estimatedFat: Int
}

struct GPTResponse: Codable {
    let choices: [GPTChoice]
}

struct GPTChoice: Codable {
    let message: GPTMessage
}

struct GPTMessage: Codable {
    let content: String
}

enum MealRecommendationError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(Int)
    case noContent
    case invalidJSON
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid server response"
        case .serverError(let code):
            return "Server error: \(code)"
        case .noContent:
            return "No content in response"
        case .invalidJSON:
            return "Invalid JSON format"
        }
    }
}

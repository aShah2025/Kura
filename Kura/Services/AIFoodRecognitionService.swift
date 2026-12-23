//
//  AIFoodRecognitionService.swift
//  Kura
//
//  Enhanced AI Food Recognition Service
//

import Foundation
import UIKit

struct NutritionData {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let sugar: Double
    let sodium: Double
    let servingSize: String
    let confidence: Double
}

struct RecognizedFoodItem {
    let id = UUID()
    let name: String
    let nutrition: NutritionData
    let estimatedWeight: Double // in grams
    let boundingBox: CGRect? // for multi-food detection
}

class AIFoodRecognitionService: ObservableObject {
    private let apiKey: String
    private let nutritionAPI: NutritionAPIService
    
    init(apiKey: String = APIConfig.openAIAPIKey) {
        self.apiKey = apiKey
        // Only using OpenAI API - no other services
        self.nutritionAPI = NutritionAPIService()
    }
    
    // TWO-STEP PROCESS:
    // Step 1: Identify what food is in the photo
    // Step 2: Get simplified nutrition data (food name + calories)
    
    func recognizeFood(from image: UIImage) async throws -> [RecognizedFoodItem] {
        print("🚀 STEP 1: Identifying food in image...")
        
        // Step 1: Identify the food
        let identifiedFoodNames = try await identifyFoodInImage(image: image)
        
        print("✅ STEP 1 COMPLETE: Found \(identifiedFoodNames.count) food(s)")
        identifiedFoodNames.forEach { print("   - \($0)") }
        
        print("🚀 STEP 2: Getting calorie data for each food...")
        
        // Step 2: Get calories for each identified food
        var recognizedItems: [RecognizedFoodItem] = []
        
        for foodName in identifiedFoodNames {
            do {
                let nutritionData = try await getNutritionData(for: foodName)
                print("✅ Got nutrition for \(foodName): \(nutritionData.calories) cal")
                
                let item = RecognizedFoodItem(
                    name: foodName,
                    nutrition: nutritionData,
                    estimatedWeight: 100, // Default to 100g
                    boundingBox: nil
                )
                recognizedItems.append(item)
            } catch {
                print("⚠️ Failed to get nutrition for \(foodName): \(error)")
                // Continue with other foods
            }
        }
        
        print("✅ STEP 2 COMPLETE: Got data for \(recognizedItems.count) foods")
        return recognizedItems
    }
    
    // STEP 1: Simple food identification from image
    private func identifyFoodInImage(image: UIImage) async throws -> [String] {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw AIError.imageProcessingFailed
        }
        
        let base64Image = imageData.base64EncodedString()
        
        let prompt = """
        Look at this food photo and identify what food items you see.
        
        Return ONLY a simple JSON array of food names, nothing else:
        ["Food Name 1", "Food Name 2"]
        
        Examples:
        ["Grilled Chicken Breast", "Brown Rice", "Steamed Broccoli"]
        ["Caesar Salad"]
        ["Pepperoni Pizza"]
        
        Requirements:
        - Be specific (e.g., "grilled chicken" not just "chicken")
        - Include preparation method if visible
        - List all visible foods
        - Return ONLY the JSON array, no other text
        """
        
        print("🤖 Using OpenAI model: \(APIConfig.visionModel)")
        
        let requestBody: [String: Any] = [
            "model": APIConfig.visionModel,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": prompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)"
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": 200
        ]
        
        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, httpResponse) = try await URLSession.shared.data(for: request)
        
        // Check for HTTP errors
        if let httpResponse = httpResponse as? HTTPURLResponse {
            switch httpResponse.statusCode {
            case 401:
                throw AIError.invalidAPIKey
            case 429:
                throw AIError.rateLimitExceeded
            case 400...499:
                throw AIError.apiKeyMissing
            case 500...599:
                throw AIError.networkError
            default:
                break
            }
        }
        
        let response = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        
        guard let content = response.choices.first?.message.content else {
            throw AIError.noResponse
        }
        
        // Parse food names from JSON array
        return try parseFoodNames(from: content)
    }
    
    // STEP 2: Get nutrition data for identified food
    private func getNutritionData(for foodName: String) async throws -> NutritionData {
        let prompt = """
        For the food "\(foodName)", provide calorie and nutrition information.
        
        Return ONLY this JSON format, no other text:
        {
          "calories": 165,
          "protein": 31.0,
          "carbs": 0.0,
          "fat": 3.6,
          "fiber": 0.0,
          "sugar": 0.0,
          "sodium": 74
        }
        
        All values should be per 100 grams.
        Use accurate, research-based nutrition data.
        """
        
        let requestBody: [String: Any] = [
            "model": APIConfig.visionModel,
            "messages": [
                [
                    "role": "user",
                    "content": prompt
                ]
            ],
            "max_tokens": 200
        ]
        
        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, httpResponse) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = httpResponse as? HTTPURLResponse {
            switch httpResponse.statusCode {
            case 401:
                throw AIError.invalidAPIKey
            case 429:
                throw AIError.rateLimitExceeded
            case 400...499:
                throw AIError.apiKeyMissing
            case 500...599:
                throw AIError.networkError
            default:
                break
            }
        }
        
        let response = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        
        guard let content = response.choices.first?.message.content else {
            throw AIError.noResponse
        }
        
        return try parseNutritionData(from: content)
    }
    
    // Parse food names from Step 1 response
    private func parseFoodNames(from jsonString: String) throws -> [String] {
        // Extract JSON from response (handle markdown formatting)
        let cleanedJSON = jsonString
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let data = cleanedJSON.data(using: .utf8) else {
            throw AIError.jsonParsingFailed
        }
        
        let foodNames = try JSONDecoder().decode([String].self, from: data)
        
        if foodNames.isEmpty {
            throw AIError.noFoodDetected
        }
        
        return foodNames
    }
    
    // Parse nutrition data from Step 2 response
    private func parseNutritionData(from jsonString: String) throws -> NutritionData {
        let cleanedJSON = jsonString
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let data = cleanedJSON.data(using: .utf8) else {
            throw AIError.jsonParsingFailed
        }
        
        let nutrition = try JSONDecoder().decode(NutritionJSON.self, from: data)
        
        return NutritionData(
            calories: nutrition.calories,
            protein: nutrition.protein,
            carbs: nutrition.carbs,
            fat: nutrition.fat,
            fiber: nutrition.fiber,
            sugar: nutrition.sugar,
            sodium: nutrition.sodium,
            servingSize: "100g",
            confidence: 0.85 // Default confidence for nutrition lookup
        )
    }
}

// MARK: - Supporting Types

struct FoodDescription {
    let name: String
    let estimatedWeight: Double
    let confidence: Double
    let preparation: String?
    let description: String
    let nutrition: NutritionData
    let boundingBox: CGRect?
}

struct FoodDescriptionJSON: Codable {
    let name: String
    let estimated_weight_grams: Double
    let confidence: Double
    let preparation: String?
    let description: String
    let nutrition: NutritionJSON
}

struct NutritionJSON: Codable {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let sugar: Double
    let sodium: Double
}

struct OpenAIResponse: Codable {
    let choices: [Choice]
    
    struct Choice: Codable {
        let message: Message
        
        struct Message: Codable {
            let content: String
        }
    }
}

enum AIError: Error, LocalizedError {
    case imageProcessingFailed
    case noResponse
    case jsonParsingFailed
    case networkError
    case apiKeyMissing
    case invalidAPIKey
    case rateLimitExceeded
    case noFoodDetected
    
    var errorDescription: String? {
        switch self {
        case .imageProcessingFailed:
            return "Failed to process the image. Please try again with a different photo."
        case .noResponse:
            return "No response from AI service. Check your internet connection."
        case .jsonParsingFailed:
            return "Failed to parse AI response. The service may be temporarily unavailable."
        case .networkError:
            return "Network error. Please check your internet connection."
        case .apiKeyMissing:
            return "OpenAI API key is missing. Please configure your API key in settings."
        case .invalidAPIKey:
            return "Invalid OpenAI API key. Please check your API key configuration."
        case .rateLimitExceeded:
            return "API rate limit exceeded. Please try again in a few minutes."
        case .noFoodDetected:
            return "No food items were detected in the image. Try taking a clearer photo with better lighting."
        }
    }
}

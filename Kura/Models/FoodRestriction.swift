//
//  FoodRestriction.swift
//  Kura
//

import Foundation
import SwiftData

@Model
final class FoodRestriction {
    var id: UUID
    var name: String
    var type: RestrictionType
    var notes: String
    var createdAt: Date
    
    init(name: String, type: RestrictionType, notes: String = "") {
        self.id = UUID()
        self.name = name
        self.type = type
        self.notes = notes
        self.createdAt = Date()
    }
}

enum RestrictionType: String, CaseIterable, Codable {
    case allergy = "Allergy"
    case intolerance = "Intolerance"
    case dietary = "Dietary Choice"
    case religious = "Religious"
    case medical = "Medical"
    case personal = "Personal Preference"
    
    var color: String {
        switch self {
        case .allergy: return "red"
        case .intolerance: return "orange"
        case .dietary: return "green"
        case .religious: return "purple"
        case .medical: return "blue"
        case .personal: return "gray"
        }
    }
    
    var icon: String {
        switch self {
        case .allergy: return "exclamationmark.triangle.fill"
        case .intolerance: return "bandage.fill"
        case .dietary: return "leaf.fill"
        case .religious: return "hands.sparkles.fill"
        case .medical: return "cross.circle.fill"
        case .personal: return "heart.fill"
        }
    }
}

enum CommonFoodRestriction: String, CaseIterable {
    // Dietary Choices
    case vegetarian = "Vegetarian"
    case vegan = "Vegan"
    case pescatarian = "Pescatarian"
    case keto = "Keto"
    case paleo = "Paleo"
    case glutenFree = "Gluten-Free"
    case dairyFree = "Dairy-Free"
    case halal = "Halal"
    case kosher = "Kosher"
    
    // Common Allergens
    case milk = "Milk"
    case eggs = "Eggs"
    case fish = "Fish"
    case shellfish = "Shellfish"
    case treeNuts = "Tree Nuts"
    case peanuts = "Peanuts"
    case wheat = "Wheat"
    case soy = "Soy"
    
    // Other Common
    case meat = "Meat"
    case alcohol = "Alcohol"
    case caffeine = "Caffeine"
    case sugar = "Added Sugar"
    
    var type: RestrictionType {
        switch self {
        case .vegetarian, .vegan, .pescatarian, .keto, .paleo, .glutenFree, .dairyFree:
            return .dietary
        case .halal, .kosher:
            return .religious
        case .milk, .eggs, .fish, .shellfish, .treeNuts, .peanuts, .wheat, .soy:
            return .allergy
        case .meat, .alcohol, .caffeine, .sugar:
            return .dietary
        }
    }
    
    var dietType: DietType? {
        switch self {
        case .vegetarian: return .vegetarian
        case .vegan: return .vegan
        case .pescatarian: return .mediterranean // closest match
        case .keto: return .keto
        case .paleo: return .paleo
        default: return nil
        }
    }
}

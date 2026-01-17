// 1. File name: PetModel.swift
// 2. Date and Time: 17-Jan-2026, 01:05 PM IST
// 3. Version: 68.1
// 4. Target group: Aro-CLI
// 5. Purpose: SwiftData Model definition. Standardized schema for pet persistence and launch states.

import Foundation
import SwiftData

@Model
final class SpeciesMetadata {
    @Attribute(.unique) var speciesId: Int
    var name: String
    var basePath: String
    var startAnimation: String
    var defaultName: String
    var iconPath: String
    @Relationship(deleteRule: .cascade) var animations: [AnimationMetadata] = []
    
    init(id: Int, name: String, path: String, start: String, defName: String, icon: String) {
        self.speciesId = id
        self.name = name
        self.basePath = path
        self.startAnimation = start
        self.defaultName = defName
        self.iconPath = icon
    }
}

@Model
final class AnimationMetadata {
    var speciesId: Int
    var name: String
    var folderName: String
    var frameCount: Int
    var baseSpeedX: Double
    var category: Int
    var minLoops: Int
    var maxLoops: Int
    
    init(speciesId: Int, name: String, folder: String, frames: Int, speed: Double, cat: Int, minL: Int, maxL: Int) {
        self.speciesId = speciesId
        self.name = name
        self.folderName = folder
        self.frameCount = frames
        self.baseSpeedX = speed
        self.category = cat
        self.minLoops = minL
        self.maxLoops = maxL
    }
}

@Model
final class FoodMetadata {
    @Attribute(.unique) var foodId: Int
    var nameKey: String
    var filename: String
    var isVegetarian: Bool
    
    init(id: Int, name: String, file: String, isVeg: Bool) {
        self.foodId = id
        self.nameKey = name
        self.filename = file
        self.isVegetarian = isVeg
    }
}

@Model
final class DietMetadata {
    var speciesId: Int
    var foodId: Int
    
    init(speciesId: Int, foodId: Int) {
        self.speciesId = speciesId
        self.foodId = foodId
    }
}

@Model
final class PetModel {
    @Attribute(.unique) var id: UUID = UUID()
    var name: String
    var speciesId: Int
    var scale: Double = 1.0
    var personalityId: Int = 3
    var speedId: Int = 4
    var physicsMode: Int = 0
    var screenEdgeMode: Int = 1
    var isLaunched: Bool = false
    var hunger: Double = 100.0
    var hungerTime: Double = 50.0
    var hungerRate: Double = 0.2
    var lastUpdate: Date = Date()
    
    init(name: String, speciesId: Int) {
        self.name = name
        self.speciesId = speciesId
        self.id = UUID()
        self.isLaunched = false
        self.lastUpdate = Date()
        self.hungerRate = 0.2
        self.hungerTime = 50.0
        self.hunger = 100.0
    }
}

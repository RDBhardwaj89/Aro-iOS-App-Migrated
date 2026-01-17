// 1. File full name: ActivityAttributes.swift
// 2. Date and time: Jan 17, 2026, 04:30 PM (IST)
// 3. Version number: 16.0
// 4. Target group: Aro-CLI & AroWidgetExtension
// 5. Purpose of this file: Defines the data contract for ActivityKit, allowing up to two pets to share predictive math anchors in the Dynamic Island.

import Foundation
import ActivityKit

struct PetActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Shared state holding a list of active pets
        var activePets: [LivePetStatus]
    }
    
    // Static identifier for the session
    var activityName: String
}

struct LivePetStatus: Codable, Hashable {
    let name: String
    let speciesId: Int
    let initialHunger: Double
    let hungerTimeMins: Double
    let syncDate: Date
    let iconPath: String
}

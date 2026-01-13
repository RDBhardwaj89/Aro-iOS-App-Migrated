// 1. File name: ActivityAttributes.swift
// 2. Version: 1.0
// 3. Date and time: Jan 12, 2026, 11:00 AM (IST)
// 4. Target group: Aro-CLI & AroWidgetExtension
// 5. Purpose: Data contract for Live Activities holding predictive math anchors for up to two pets.

import Foundation
import ActivityKit

struct PetActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // 🛠 THE ANCHOR DATA
        // This list will hold max 2 pets with their "Start Hunger" and "Decay Rate"
        var activePets: [LivePetStatus]
    }
    
    // Static ID for the activity
    var activityName: String
}

struct LivePetStatus: Codable, Hashable {
    let name: String
    let speciesId: Int
    let initialHunger: Double
    let hungerTimeMins: Double // Used for predictive math on the Island
    let syncDate: Date         // The "Anchor Time"
    let iconPath: String
}

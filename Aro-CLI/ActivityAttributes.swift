// 1. File full name: ActivityAttributes.swift
// 2. Date and time: Jan 17, 2026, 05:20 PM (IST)
// 3. Version number: 18.0
// 4. Target group: Aro-CLI & AroWidgetExtension
// 5. Purpose of this file: Unified data contract for Live Activity synchronization.

import Foundation
import ActivityKit

struct PetActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Synchronized list of active pets for multi-pet Island layout
        var activePets: [LivePetStatus]
    }
    
    // Static session identifier
    var activityName: String
}

struct LivePetStatus: Codable, Hashable {
    // Basic Metadata
    let name: String
    let speciesId: Int
    
    // Background Prediction Anchors
    let initialHunger: Double
    let hungerTimeMins: Double
    let hungerRatePerMin: Double
    
    // Temporal Anchor
    let syncDate: Date
    
    // Asset Reference
    let iconPath: String
}

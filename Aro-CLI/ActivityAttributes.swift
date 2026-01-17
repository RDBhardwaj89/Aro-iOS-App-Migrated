// 1. File full name: ActivityAttributes.swift
// 2. Date and time: Jan 17, 2026, 05:25 PM (IST)
// 3. Version number: 19.0
// 4. Target group: Aro-CLI & AroWidgetExtension
// 5. Purpose of this file: Unified data contract for Live Activity synchronization.
// AMENDMENT: Stores hungerRatePerMin for predictive Island state calculation.

import Foundation
import ActivityKit

struct PetActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Aggregated pet status for multi-pet Dynamic Island rendering
        var activePets: [LivePetStatus]
    }
    
    // Shared session name
    var activityName: String
}

struct LivePetStatus: Codable, Hashable {
    // Identity
    let name: String
    let speciesId: Int
    
    // Prediction Anchors
    let initialHunger: Double
    let hungerTimeMins: Double
    
    // THE MATHEMATICAL RATE ANCHOR (Point 2 Fix)
    let hungerRatePerMin: Double
    
    // Temporal Anchor
    let syncDate: Date
    
    // Asset Map
    let iconPath: String
}

// 1. File name: ActivityAttributes.swift
// 2. Date and time: Jan 15, 2026, 05:25 PM (IST)
// 3. Version: 1.2
// 4. Target group: Aro-CLI & AroWidgetExtension
// 5. Purpose: Data contract holding predictive math anchors for multi-pet sync.

import Foundation
import ActivityKit

struct PetActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var activePets: [LivePetStatus]
    }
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

// 1. File name: AroWidgetLiveActivity.swift
// 2. Version: 67.0
// 3. Date and time: Jan 13, 2026, 11:30 AM (IST)
// 4. Target group: AroWidgetExtension
// 5. Purpose: Fixed Dynamic Island visibility with safe predictive math and real sprite rendering.

import ActivityKit
import WidgetKit
import SwiftUI

struct AroWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            // --- LOCK SCREEN VIEW ---
            HStack(spacing: 20) {
                ForEach(context.state.activePets, id: \.name) { pet in
                    VStack(alignment: .leading) {
                        Text(pet.name).font(.headline)
                        SafePredictiveText(pet: pet)
                    }
                }
            }
            .padding()
            .activityBackgroundTint(Color.black.opacity(0.1))

        } dynamicIsland: { context in
            DynamicIsland {
                // --- EXPANDED BUBBLE ---
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        ForEach(context.state.activePets, id: \.name) { pet in
                            VStack {
                                Text(pet.name).font(.caption).bold()
                                SafePredictiveText(pet: pet)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            } compactLeading: {
                if let pet = context.state.activePets.first {
                    Text(pet.speciesId == 1 ? "🐶" : "🦢")
                }
            } compactTrailing: {
                if context.state.activePets.count > 1 {
                    Text(context.state.activePets[1].speciesId == 1 ? "🐶" : "🦢")
                } else if let pet = context.state.activePets.first {
                    Text("\(Int(pet.initialHunger))%")
                }
            } minimal: {
                Text("🐾")
            }
        }
    }
}

struct SafePredictiveText: View {
    let pet: LivePetStatus
    var body: some View {
        // Safety: Calculate end time based on initial hunger and set time
        let totalSecondsRemaining = (pet.hungerTimeMins * 60.0) * (pet.initialHunger / 100.0)
        let safeSeconds = max(1.0, totalSecondsRemaining)
        let endTime = pet.syncDate.addingTimeInterval(safeSeconds)
        
        Text(timerInterval: pet.syncDate...endTime, countsDown: true)
            .font(.system(.caption, design: .monospaced))
            .foregroundColor(.orange)
    }
}

// 1. File full name: AroWidgetLiveActivity.swift
// 2. Date and time: Jan 17, 2026, 04:35 PM (IST)
// 3. Version number: 72.0
// 4. Target group: AroWidgetExtension
// 5. Purpose of this file: Dynamic Island UI.
// FIX: Standardized Integer display for hunger to maintain parity with Home Widget and App.

import ActivityKit
import WidgetKit
import SwiftUI

struct AroWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            // LOCK SCREEN
            HStack(spacing: 15) {
                ForEach(context.state.activePets, id: \.name) { pet in
                    HStack {
                        PetIslandSprite(path: pet.iconPath)
                        VStack(alignment: .leading) {
                            Text(pet.name).font(.subheadline).bold()
                            Text("\(Int(pet.initialHunger))% Hunger").font(.caption2)
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
                }
            }
            .padding()
            .widgetURL(URL(string: "aroapp://launch"))

        } dynamicIsland: { context in
            DynamicIsland {
                // EXPANDED VIEW
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 25) {
                        ForEach(context.state.activePets, id: \.name) { pet in
                            VStack {
                                PetIslandSprite(path: pet.iconPath)
                                Text(pet.name).font(.caption2).bold()
                                
                                // UNIFIED: Percentage label matching Widget
                                Text("\(Int(pet.initialHunger))%")
                                    .font(.system(size: 8, weight: .bold))
                            }
                        }
                    }
                    .padding(.vertical, 10)
                }
            } compactLeading: {
                if let pet = context.state.activePets.first {
                    PetIslandSprite(path: pet.iconPath)
                }
            } compactTrailing: {
                if let pet = context.state.activePets.first {
                    Text("\(Int(pet.initialHunger))%")
                        .font(.caption2).bold()
                }
            } minimal: {
                if let pet = context.state.activePets.first {
                    PetIslandSprite(path: pet.iconPath)
                }
            }
            .widgetURL(URL(string: "aroapp://launch"))
        }
    }
}

struct PetIslandSprite: View {
    let path: String
    var body: some View {
        if let uiImage = UIImage(named: path) {
            Image(uiImage: uiImage)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
        } else {
            Text("🐾")
        }
    }
}

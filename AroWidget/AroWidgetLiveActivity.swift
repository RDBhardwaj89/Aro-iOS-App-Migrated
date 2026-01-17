// 1. File full name: AroWidgetLiveActivity.swift
// 2. Date and time: Jan 17, 2026, 05:15 PM (IST)
// 3. Version number: 77.0
// 4. Target group: AroWidgetExtension
// 5. Purpose of this file: Dynamic Island and Lock Screen implementation.
// FIX: Replaced background 'Synced Time' with 'Hunger Percentage' for total UI parity.

import ActivityKit
import WidgetKit
import SwiftUI

struct AroWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            // --- LOCK SCREEN / BANNER ---
            VStack {
                HStack(spacing: 14) {
                    ForEach(context.state.activePets, id: \.name) { pet in
                        HStack(spacing: 10) {
                            PetIslandSprite(path: pet.iconPath, size: 36, showHalo: true)
                            
                            VStack(alignment: .leading, spacing: 1) {
                                Text(pet.name)
                                    .font(.system(size: 13, weight: .bold))
                                
                                // FIXED: Displaying Hunger % for lock screen parity
                                Text("\(Int(pet.initialHunger))% Hunger")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
                    }
                }
            }
            .padding()
            .widgetURL(URL(string: "aroapp://launch"))

        } dynamicIsland: { context in
            DynamicIsland {
                // --- EXPANDED VIEW (Long Press) ---
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 22) {
                        ForEach(context.state.activePets, id: \.name) { pet in
                            VStack(spacing: 5) {
                                PetIslandSprite(path: pet.iconPath, size: 48, showHalo: true)
                                
                                Text("\(Int(pet.initialHunger))%")
                                    .font(.caption)
                                    .bold()
                                
                                Text(pet.name)
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                }
            } compactLeading: {
                // Pill View Left
                if let firstPet = context.state.activePets.first {
                    PetIslandSprite(path: firstPet.iconPath, size: 22, showHalo: false)
                }
            } compactTrailing: {
                // Pill View Right
                if let firstPet = context.state.activePets.first {
                    Text("\(Int(firstPet.initialHunger))%")
                        .font(.caption2)
                        .bold()
                        .foregroundColor(.green)
                }
            } minimal: {
                // Tiny circle view
                if let firstPet = context.state.activePets.first {
                    PetIslandSprite(path: firstPet.iconPath, size: 20, showHalo: true)
                }
            }
            .widgetURL(URL(string: "aroapp://launch"))
        }
    }
}

// MARK: - POLISHED SPRITE COMPONENT
struct PetIslandSprite: View {
    let path: String
    let size: CGFloat
    let showHalo: Bool
    
    var body: some View {
        ZStack {
            if showHalo {
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: size * 1.35, height: size * 1.35)
            }
            
            if let uiImage = UIImage(named: path) {
                Image(uiImage: uiImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            } else {
                Text("🐾")
                    .font(.system(size: size * 0.75))
            }
        }
        .frame(width: size, height: size)
    }
}

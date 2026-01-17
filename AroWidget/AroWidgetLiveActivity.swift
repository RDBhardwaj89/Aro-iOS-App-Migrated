// 1. File full name: AroWidgetLiveActivity.swift
// 2. Date and time: Jan 17, 2026, 05:40 PM (IST)
// 3. Version number: 79.0
// 4. Target group: AroWidgetExtension
// 5. Purpose of this file: Dynamic Island UI.
// FIX: Dynamic halo colors (Red/Amber/Green) applied to Lock Screen and Island states for app parity.

import ActivityKit
import WidgetKit
import SwiftUI

struct AroWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            // --- LOCK SCREEN ---
            VStack {
                HStack(spacing: 15) {
                    ForEach(context.state.activePets, id: \.name) { pet in
                        HStack(spacing: 12) {
                            PetIslandSprite(path: pet.iconPath, hunger: pet.initialHunger, size: 36)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pet.name).font(.system(size: 13, weight: .black))
                                Text("\(Int(pet.initialHunger))% Hunger")
                                    .font(.system(size: 11, weight: .bold)).foregroundColor(.secondary)
                            }
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial))
                    }
                }
            }
            .padding()
            .widgetURL(URL(string: "aroapp://launch"))

        } dynamicIsland: { context in
            DynamicIsland {
                // --- EXPANDED ---
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 22) {
                        ForEach(context.state.activePets, id: \.name) { pet in
                            VStack(spacing: 6) {
                                PetIslandSprite(path: pet.iconPath, hunger: pet.initialHunger, size: 48)
                                Text("\(Int(pet.initialHunger))%").font(.system(size: 11, weight: .black))
                                Text(pet.name).font(.system(size: 8, weight: .bold)).foregroundColor(.secondary)
                            }
                        }
                    }.padding(.vertical, 14)
                }
            } compactLeading: {
                if let p = context.state.activePets.first {
                    PetIslandSprite(path: p.iconPath, hunger: p.initialHunger, size: 22)
                }
            } compactTrailing: {
                if let p = context.state.activePets.first {
                    Text("\(Int(p.initialHunger))%").font(.caption2).bold()
                        .foregroundColor(p.initialHunger < 50 ? .red : (p.initialHunger < 80 ? .orange : .green))
                }
            } minimal: {
                if let p = context.state.activePets.first {
                    PetIslandSprite(path: p.iconPath, hunger: p.initialHunger, size: 20)
                }
            }
            .widgetURL(URL(string: "aroapp://launch"))
        }
    }
}

struct PetIslandSprite: View {
    let path: String
    let hunger: Double
    let size: CGFloat
    
    private var dynamicHaloColor: Color {
        if hunger < 50.0 { return .red }
        if hunger < 80.0 { return .orange }
        return .green
    }
    
    var body: some View {
        ZStack {
            // THE ADAPTIVE HALO
            Circle()
                .fill(dynamicHaloColor.opacity(0.25))
                .frame(width: size * 1.3, height: size * 1.3)
                .blur(radius: size * 0.1)
            
            if let uiImage = UIImage(named: path) {
                Image(uiImage: uiImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            } else { Text("🐾").font(.system(size: size * 0.75)) }
        }
        .frame(width: size, height: size)
    }
}

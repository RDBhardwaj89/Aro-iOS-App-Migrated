// 1. File name: AroWidgetLiveActivity.swift
// 2. Date and time: 16-Jan-2026, 05:30 PM IST
// 3. Version: 70.9
// 4. Purpose: Professional Dynamic Island UI with Blue Folder Sprite support.

import ActivityKit
import WidgetKit
import SwiftUI

struct AroWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetActivityAttributes.self) { context in
            // LOCK SCREEN
            HStack(spacing: 20) {
                ForEach(context.state.activePets, id: \.name) { pet in
                    HStack {
                        PetIslandSprite(path: pet.iconPath)
                        VStack(alignment: .leading) {
                            Text(pet.name).font(.headline)
                            Text("\(Int(pet.initialHunger))%").font(.caption)
                        }
                    }
                }
            }
            .padding()
            .widgetURL(URL(string: "aroapp://launch"))
            
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 25) {
                        ForEach(context.state.activePets, id: \.name) { pet in
                            VStack {
                                PetIslandSprite(path: pet.iconPath)
                                Text(pet.name).font(.caption2).bold()
                                Text("\(Int(pet.initialHunger))%").font(.system(size: 8))
                            }
                        }
                    }.padding()
                }
            } compactLeading: {
                if let pet = context.state.activePets.first { PetIslandSprite(path: pet.iconPath) }
            } compactTrailing: {
                if let pet = context.state.activePets.first { Text("\(Int(pet.initialHunger))%").font(.caption2).bold() }
            } minimal: {
                if let pet = context.state.activePets.first { PetIslandSprite(path: pet.iconPath) }
            }
            .widgetURL(URL(string: "aroapp://launch"))
        }
    }
}

struct PetIslandSprite: View {
    let path: String
    var body: some View {
        // ROBUST BLUE FOLDER RESOLVER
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

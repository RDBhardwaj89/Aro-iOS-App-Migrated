// 1. File name: AroWidget.swift
// 2. Date and time: Jan 17, 2026, 12:00 PM (IST)
// 3. Version: 62.8
// 4. Target group: AroWidgetExtension
// 5. Purpose: Home Widget UI for multi-pet monitoring.
// FIX: Corrects sprite path duplication to restore custom pet images from Blue Folders.
// FIX: Maintains pet name visibility and high-contrast status indicators.

import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    // Shared Data Bridge
    let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")

    func placeholder(in context: Context) -> SimpleEntry {
        let p = WidgetPetStatus(id: UUID(), name: "Aro", hunger: 100.0, speciesId: 1, iconPath: "PetAssets/Dog/dog-exotic-walk/sprite_0001")
        return SimpleEntry(date: Date(), pets: [p])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {
        var displayPets: [WidgetPetStatus] = []
        
        // Fetch the active pets list from the shared App Group
        if let data = sharedSuite?.data(forKey: "activePetsList"),
           let decoded = try? JSONDecoder().decode([WidgetPetStatus].self, from: data) {
            // Sort by hunger so the most needy pet is shown first
            displayPets = decoded.sorted(by: { $0.hunger < $1.hunger })
        }
        
        // Display up to 2 pets in the systemMedium layout
        let entry = SimpleEntry(date: Date(), pets: Array(displayPets.prefix(2)))
        let timeline = Timeline(entries: [entry], policy: .atEnd)
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let pets: [WidgetPetStatus]
}

struct AroWidgetEntryView : View {
    var entry: Provider.Entry
    
    var body: some View {
        HStack(spacing: 0) {
            if entry.pets.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray.fill")
                        .font(.title)
                        .foregroundColor(.gray.opacity(0.5))
                    Text("No pets launched")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
            } else {
                ForEach(entry.pets, id: \.id) { pet in
                    PetStatusColumn(pet: pet)
                    
                    // Add vertical separator between pets
                    if pet.id != entry.pets.last?.id {
                        Divider()
                            .padding(.vertical, 20)
                            .opacity(0.15)
                    }
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct PetStatusColumn: View {
    let pet: WidgetPetStatus
    
    var body: some View {
        VStack(spacing: 8) {
            // 1. PET SPRITE
            // Logic: pet.iconPath already contains "PetAssets/..." from PetViewModel.swift
            if let uiImage = UIImage(named: pet.iconPath) {
                Image(uiImage: uiImage)
                    .resizable()
                    .interpolation(.none) // Keeps 32x32 pixel art sharp
                    .scaledToFit()
                    .frame(width: 48, height: 48)
            } else {
                // Fallback icon if image resolution fails
                Image(systemName: pet.speciesId == 1 ? "dog" : "bird")
                    .font(.system(size: 30))
                    .foregroundColor(.gray)
            }
            
            // 2. PET NAME
            Text(pet.name)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .lineLimit(1)
            
            // 3. VITALITY DOTS
            HStack(spacing: 5) {
                Circle().fill(pet.hunger < 50 ? Color.red : Color.red.opacity(0.1)).frame(width: 7, height: 7)
                Circle().fill(pet.hunger >= 50 && pet.hunger < 80 ? Color.orange : Color.orange.opacity(0.1)).frame(width: 7, height: 7)
                Circle().fill(pet.hunger >= 80 ? Color.green : Color.green.opacity(0.1)).frame(width: 7, height: 7)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.05))
            .cornerRadius(8)
            
            // 4. HUNGER PERCENTAGE
            Text("\(Int(pet.hunger))%")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct AroWidget: Widget {
    let kind: String = "AroWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            AroWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Aro Health")
        .description("Monitor your pets' status.")
        .supportedFamilies([.systemMedium])
    }
}

// 1. File full name: AroWidget.swift
// 2. Date and time: Jan 17, 2026, 05:10 PM (IST)
// 3. Version number: 66.0
// 4. Target group: AroWidgetExtension
// 5. Purpose of this file: Home Screen Widget.
// FIX: Implementation of a 12-entry Timeline Prediction loop (2 hours) for background hunger simulation.

import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")

    func placeholder(in context: Context) -> SimpleEntry {
        let dummy = WidgetPetStatus(
            id: UUID(),
            name: "Aro",
            hunger: 100.0,
            speciesId: 1,
            iconPath: "PetAssets/Dog/dog-exotic-walk/sprite_0001"
        )
        return SimpleEntry(date: Date(), pets: [dummy])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {
        var entries: [SimpleEntry] = []
        var basePets: [WidgetPetStatus] = []
        
        // Fetch static data anchor from app group
        if let data = sharedSuite?.data(forKey: "activePetsList"),
           let decoded = try? JSONDecoder().decode([WidgetPetStatus].self, from: data) {
            basePets = decoded
        }

        // --- BACKGROUND TIMELINE PREDICTION ---
        // We create 12 predicted states spanning the next 2 hours
        let anchorTime = Date()
        
        // Loop every 10 minutes for 120 minutes total
        for step in stride(from: 0, through: 120, by: 10) {
            let targetDate = Calendar.current.date(
                byAdding: .minute,
                value: step,
                to: anchorTime
            )!
            
            let predictedList = basePets.map { pet -> WidgetPetStatus in
                // Calculate loss over the current offset
                // Rate: 100% / 50 min = 2% per minute
                let decayRate = 2.0
                let minuteDelta = Double(step)
                let predictedHunger = max(0.0, pet.hunger - (minuteDelta * decayRate))
                
                return WidgetPetStatus(
                    id: pet.id,
                    name: pet.name,
                    hunger: predictedHunger,
                    speciesId: pet.speciesId,
                    iconPath: pet.iconPath
                )
            }
            
            let entry = SimpleEntry(date: targetDate, pets: predictedList)
            entries.append(entry)
        }

        // Request a full refresh once the 2-hour window is exhausted
        let timeline = Timeline(entries: entries, policy: .atEnd)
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
        HStack {
            if entry.pets.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "hand.wave.fill")
                        .font(.title)
                        .foregroundColor(.gray)
                    Text("Launch a pet!")
                        .font(.caption)
                }
            } else {
                ForEach(entry.pets, id: \.id) { pet in
                    VStack(spacing: 5) {
                        if let uiImage = UIImage(named: pet.iconPath) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .frame(width: 44, height: 44)
                        }
                        
                        Text("\(Int(pet.hunger))%")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                        
                        Text(pet.name)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct AroWidget: Widget {
    let kind: String = "AroWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            AroWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Aro Pet Health")
        .description("Predicts pet hunger in the background.")
        .supportedFamilies([.systemMedium])
    }
}

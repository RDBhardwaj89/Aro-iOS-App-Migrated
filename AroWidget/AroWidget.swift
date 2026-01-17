// 1. File full name: AroWidget.swift
// 2. Date and time: Jan 17, 2026, 05:35 PM (IST)
// 3. Version number: 68.0
// 4. Target group: AroWidgetExtension
// 5. Purpose of this file: Home Screen Widget UI.
// FIX: Added blurred vitality halos (Red/Amber/Green) behind pet sprites to match main app parity.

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
            iconPath: "PetAssets/Dog/dog-exotic-walk/sprite_0001",
            hungerRatePerMin: 2.0
        )
        return SimpleEntry(date: Date(), pets: [dummy])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {
        var entries: [SimpleEntry] = []
        var basePets: [WidgetPetStatus] = []
        
        if let data = sharedSuite?.data(forKey: "activePetsList"),
           let decoded = try? JSONDecoder().decode([WidgetPetStatus].self, from: data) {
            basePets = decoded
        }

        let anchorPoint = Date()
        for offset in stride(from: 0, through: 120, by: 10) {
            let predictionDate = Calendar.current.date(byAdding: .minute, value: offset, to: anchorPoint)!
            let predictedPets = basePets.map { pet -> WidgetPetStatus in
                let rate = pet.hungerRatePerMin
                let delta = Double(offset)
                let calculatedHunger = max(0.0, pet.hunger - (delta * rate))
                
                return WidgetPetStatus(
                    id: pet.id, name: pet.name, hunger: calculatedHunger, speciesId: pet.speciesId,
                    iconPath: pet.iconPath, hungerRatePerMin: pet.hungerRatePerMin
                )
            }
            entries.append(SimpleEntry(date: predictionDate, pets: predictedPets))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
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
                Text("No pets launched").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(entry.pets, id: \.id) { pet in
                    PetStatusColumn(pet: pet)
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct PetStatusColumn: View {
    let pet: WidgetPetStatus
    
    // Logic Parity with Main App
    private var haloColor: Color {
        if pet.hunger < 50.0 { return .red }
        if pet.hunger < 80.0 { return .orange }
        return .green
    }
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // 1. THE HALO (Visual Requirement)
                Circle()
                    .fill(haloColor.opacity(0.3))
                    .frame(width: 45, height: 45)
                    .blur(radius: 8)
                
                if let uiImage = UIImage(named: pet.iconPath) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                }
            }
            
            Text("\(Int(pet.hunger))%")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
            
            Text(pet.name)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct AroWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AroWidget", provider: Provider()) { entry in
            AroWidgetEntryView(entry: entry)
        }
        .supportedFamilies([.systemMedium])
    }
}

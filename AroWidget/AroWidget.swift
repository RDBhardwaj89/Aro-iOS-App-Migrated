// 1. File name: AroWidget.swift
// 2. Date and time: 16-Jan-2026, 11:40 AM IST
// 3. Version: 62.5
// 4. Target group: AroWidgetExtension
// 5. Purpose: Home Widget UI. Synchronized to 'activePetsList' JSON key.

import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    let sharedSuite = UserDefaults(suiteName: "group.com.BrainBliss.Aro-CLI")

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), pets: [])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {
        var displayPets: [WidgetPetStatus] = []
        if let data = sharedSuite?.data(forKey: "activePetsList"),
           let decoded = try? JSONDecoder().decode([WidgetPetStatus].self, from: data) {
            displayPets = decoded
        }
        let entry = SimpleEntry(date: Date(), pets: displayPets)
        completion(Timeline(entries: [entry], policy: .atEnd))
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
                    VStack {
                        if let uiImage = UIImage(named: pet.iconPath) {
                            Image(uiImage: uiImage).resizable().scaledToFit().frame(width: 40)
                        } else {
                            Text(pet.speciesId == 1 ? "🐶" : "🦢")
                        }
                        Text("\(Int(pet.hunger))%").font(.caption2).bold()
                    }
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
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

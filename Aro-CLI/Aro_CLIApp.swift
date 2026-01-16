// 1. File name: Aro_CLIApp.swift
// 2. Version: 70.2
// 3. Purpose: App Entry. Added onOpenURL to handle interaction from Dynamic Island.

import SwiftUI
import SwiftData

@main
struct Aro_CLIApp: App {
    let container: ModelContainer

    init() {
        let appGroupID = "group.com.BrainBliss.Aro-CLI"
        let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)!
        let supportURL = groupURL.appendingPathComponent("Library/Application Support")
        try? FileManager.default.createDirectory(at: supportURL, withIntermediateDirectories: true)
        let config = ModelConfiguration(url: supportURL.appendingPathComponent("default.store"))

        do {
            container = try ModelContainer(for: PetModel.self, SpeciesMetadata.self, AnimationMetadata.self, FoodMetadata.self, DietMetadata.self, configurations: config)
        } catch { fatalError("SwiftData Failure: \(error)") }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    print("Pet App Awakened by Island: \(url)")
                }
        }
        .modelContainer(container)
    }
}

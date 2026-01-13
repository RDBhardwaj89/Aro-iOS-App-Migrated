// 1. File name: Aro_CLIApp.swift
// 2. Version: 67.0
// 3. Date and time: Jan 13, 2026, 11:30 AM (IST)
// 4. Target group: Aro-CLI
// 5. Purpose: Professional entry point. Isolates database to local storage to fix Simulator/iPad Sandbox crashes.

import SwiftUI
import SwiftData

@main
struct Aro_CLIApp: App {
    let container: ModelContainer

    init() {
        do {
            // Explicitly set to Local (Non-Shared) folder to stop Sandbox errors
            let config = ModelConfiguration(isStoredInMemoryOnly: false)
            container = try ModelContainer(
                for: PetModel.self,
                SpeciesMetadata.self,
                AnimationMetadata.self,
                FoodMetadata.self,
                DietMetadata.self,
                configurations: config
            )
        } catch {
            fatalError("Failed to initialize model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}

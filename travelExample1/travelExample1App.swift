//
//  travelExample1App.swift
//  travelExample1
//
//  Created by John Leahy on 2025-11-30.
//

import SwiftUI
import SwiftData

@main
struct travelExample1App: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
            Photo.self,
            Place.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}

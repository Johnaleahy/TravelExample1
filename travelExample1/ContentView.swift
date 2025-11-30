//
//  ContentView.swift
//  travelExample1
//
//  Created by John Leahy on 2025-11-30.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            PlacesListView()
                .tabItem {
                    Label("Places", systemImage: "map")
                }
                .tag(0)

            AllPhotosView()
                .tabItem {
                    Label("Photos", systemImage: "photo.stack")
                }
                .tag(1)

            StatsView()
                .tabItem {
                    Label("Stats", systemImage: "chart.bar")
                }
                .tag(2)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Item.self, Photo.self, Place.self], inMemory: true)
}

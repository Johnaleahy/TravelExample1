import SwiftUI
import SwiftData
import MapKit

struct PlacesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Place.lastVisitDate, order: .reverse) private var places: [Place]
    @State private var searchText = ""
    @State private var selectedPlace: Place?
    @State private var showingImporter = false

    var filteredPlaces: [Place] {
        if searchText.isEmpty {
            return places
        } else {
            return places.filter { place in
                place.name.localizedCaseInsensitiveContains(searchText) ||
                place.city?.localizedCaseInsensitiveContains(searchText) == true ||
                place.country?.localizedCaseInsensitiveContains(searchText) == true
            }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if places.isEmpty {
                    emptyStateView
                } else {
                    placesList
                }
            }
            .navigationTitle("Places")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingImporter = true
                    }) {
                        Image(systemName: "photo.badge.plus")
                    }
                }
            }
            .sheet(isPresented: $showingImporter) {
                PhotoImportView(modelContext: modelContext)
            }
            .sheet(item: $selectedPlace) { place in
                PlaceDetailView(place: place)
            }
            .searchable(text: $searchText, prompt: "Search places")
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "map")
                .font(.system(size: 80))
                .foregroundColor(.gray)

            Text("No Places Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Import photos to discover the places you've visited")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button(action: {
                showingImporter = true
            }) {
                Label("Import Photos", systemImage: "photo.badge.plus")
                    .font(.headline)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .padding(.top, 10)
        }
    }

    private var placesList: some View {
        List {
            ForEach(filteredPlaces) { place in
                PlaceRow(place: place)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedPlace = place
                    }
            }
            .onDelete(perform: deletePlaces)
        }
    }

    private func deletePlaces(offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredPlaces[index])
        }
    }
}

struct PlaceRow: View {
    let place: Place
    @State private var thumbnailImage: UIImage?

    var body: some View {
        HStack(spacing: 15) {
            // Thumbnail or map preview
            thumbnailView
                .frame(width: 80, height: 80)
                .cornerRadius(8)

            // Place information
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.headline)
                    .lineLimit(1)

                HStack {
                    Image(systemName: "location.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(place.city ?? place.country ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                HStack {
                    Image(systemName: "photo.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text("\(place.photos.count) photos")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    Text(place.dateRange)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .task {
            loadThumbnail()
        }
    }

    @ViewBuilder
    private var thumbnailView: some View {
        if let image = thumbnailImage {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            // Map preview as fallback
            Map(interactionModes: []) {
                Marker(place.name, coordinate: place.coordinate)
            }
            .disabled(true)
        }
    }

    private func loadThumbnail() {
        // Load the first photo's thumbnail
        if let firstPhoto = place.photos.first,
           let thumbnailData = firstPhoto.thumbnailData,
           let image = UIImage(data: thumbnailData) {
            thumbnailImage = image
        }
    }
}
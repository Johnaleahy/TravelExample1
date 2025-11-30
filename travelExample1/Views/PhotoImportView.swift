import SwiftUI
import PhotosUI
import SwiftData

struct PhotoImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var importService: PhotoImportService
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var isPickerPresented = false

    init(modelContext: ModelContext) {
        _importService = StateObject(wrappedValue: PhotoImportService(modelContext: modelContext))
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if importService.isImporting {
                    importProgressView
                } else {
                    importStartView
                }
            }
            .padding()
            .navigationTitle("Import Photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(importService.isImporting)
                }
            }
        }
        .photosPicker(
            isPresented: $isPickerPresented,
            selection: $selectedItems,
            maxSelectionCount: 100,
            matching: .images,
            photoLibrary: .shared()
        )
        .onChange(of: selectedItems) { oldValue, newValue in
            if !newValue.isEmpty {
                Task {
                    await importService.importPhotos(from: newValue)
                    selectedItems = []
                }
            }
        }
    }

    private var importStartView: some View {
        VStack(spacing: 30) {
            // Icon and description
            VStack(spacing: 15) {
                Image(systemName: "photo.stack")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)

                Text("Import Your Travel Photos")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Select photos from your library. The app will automatically extract location data and organize them by places you've visited.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            // Features list
            VStack(alignment: .leading, spacing: 12) {
                FeatureRow(icon: "location.fill", title: "Automatic Location Detection", description: "Extract GPS data from photo metadata")
                FeatureRow(icon: "map.fill", title: "Place Clustering", description: "Group photos taken at the same location")
                FeatureRow(icon: "calendar", title: "Timeline Organization", description: "See when you visited each place")
            }
            .padding(.horizontal)

            Spacer()

            // Import button
            Button(action: {
                isPickerPresented = true
            }) {
                Label("Select Photos", systemImage: "photo.badge.plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal)
        }
    }

    private var importProgressView: some View {
        VStack(spacing: 20) {
            // Progress indicator
            ProgressView(value: importService.importProgress) {
                Text(importService.importStatus)
                    .font(.headline)
            }
            .progressViewStyle(.linear)
            .padding(.horizontal)

            // Stats
            HStack(spacing: 40) {
                VStack {
                    Text("\(importService.importedPhotosCount)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Imported")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                VStack {
                    Text("\(importService.totalPhotosToImport)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if importService.importProgress >= 1.0 {
                Button("Done") {
                    dismiss()
                }
                .font(.headline)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
        }
        .padding()
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
    }
}
import SwiftUI
import SwiftData
import Photos

struct AllPhotosView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Photo.dateTaken, order: .reverse) private var photos: [Photo]
    @State private var selectedPhoto: Photo?
    @State private var showingImporter = false

    // Grid layout
    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 2)
    ]

    var body: some View {
        NavigationStack {
            Group {
                if photos.isEmpty {
                    emptyStateView
                } else {
                    photosGrid
                }
            }
            .navigationTitle("All Photos")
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
            .sheet(item: $selectedPhoto) { photo in
                PhotoDetailView(photo: photo)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.stack")
                .font(.system(size: 80))
                .foregroundColor(.gray)

            Text("No Photos Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Import photos from your library to get started")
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

    private var photosGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(photos) { photo in
                    PhotoGridItem(photo: photo)
                        .onTapGesture {
                            selectedPhoto = photo
                        }
                }
            }
            .padding(.horizontal, 2)
        }
    }
}

struct PhotoGridItem: View {
    let photo: Photo
    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Photo thumbnail
            Group {
                if let image = image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(1, contentMode: .fill)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .aspectRatio(1, contentMode: .fill)
                        .overlay(
                            ProgressView()
                                .scaleEffect(0.5)
                        )
                }
            }

            // Location indicator
            if photo.hasLocation {
                Image(systemName: "location.fill")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(4)
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(4)
                    .padding(4)
            }
        }
        .task {
            await loadThumbnail()
        }
    }

    private func loadThumbnail() async {
        if let thumbnailData = photo.thumbnailData {
            image = UIImage(data: thumbnailData)
        } else if let assetId = photo.originalAssetIdentifier {
            await loadFromPhotoLibrary(assetId: assetId)
        }
    }

    private func loadFromPhotoLibrary(assetId: String) async {
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
        guard let asset = fetchResult.firstObject else { return }

        await withCheckedContinuation { continuation in
            let manager = PHImageManager.default()
            let options = PHImageRequestOptions()
            options.isSynchronous = false
            options.isNetworkAccessAllowed = true

            manager.requestImage(
                for: asset,
                targetSize: CGSize(width: 200, height: 200),
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                self.image = image
                continuation.resume()
            }
        }
    }
}
import SwiftUI
import SwiftData
import MapKit
import Photos

struct PlaceDetailView: View {
    let place: Place
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhoto: Photo?
    @State private var region: MKCoordinateRegion

    init(place: Place) {
        self.place = place
        _region = State(initialValue: MKCoordinateRegion(
            center: place.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Map view
                    mapSection

                    // Place information
                    placeInfoSection

                    // Photo gallery
                    photoGallerySection
                }
                .padding(.bottom, 20)
            }
            .navigationTitle(place.name)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(item: $selectedPhoto) { photo in
            PhotoDetailView(photo: photo)
        }
    }

    private var mapSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Map(position: .constant(.region(region))) {
                Marker(place.name, coordinate: place.coordinate)
                    .tint(.red)
            }
            .frame(height: 200)
            .cornerRadius(12)
            .padding(.horizontal)

            // Address
            if !place.fullAddress.isEmpty && place.fullAddress != "Unknown Location" {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                    Text(place.fullAddress)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
            }
        }
    }

    private var placeInfoSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Visit Information")
                .font(.headline)
                .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                InfoCard(
                    icon: "calendar",
                    title: "First Visit",
                    value: formatDate(place.firstVisitDate)
                )

                InfoCard(
                    icon: "calendar.badge.clock",
                    title: "Last Visit",
                    value: formatDate(place.lastVisitDate)
                )

                InfoCard(
                    icon: "photo.stack",
                    title: "Photos",
                    value: "\(place.photos.count)"
                )

                InfoCard(
                    icon: "number",
                    title: "Total Visits",
                    value: "\(place.visitCount)"
                )
            }
            .padding(.horizontal)
        }
    }

    private var photoGallerySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Photos")
                    .font(.headline)
                Spacer()
                Text("\(place.photos.count) total")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(place.photos.sorted(by: { $0.dateTaken < $1.dateTaken })) { photo in
                        PhotoThumbnail(photo: photo)
                            .onTapGesture {
                                selectedPhoto = photo
                            }
                    }
                }
                .padding(.horizontal)
            }
            .frame(height: 120)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

struct InfoCard: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                    .font(.title3)
                Spacer()
            }

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.headline)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

struct PhotoThumbnail: View {
    let photo: Photo
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 100, height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .frame(width: 100, height: 100)
                    .overlay(
                        ProgressView()
                            .scaleEffect(0.5)
                    )
            }
        }
        .task {
            loadImage()
        }
    }

    private func loadImage() {
        if let thumbnailData = photo.thumbnailData {
            image = UIImage(data: thumbnailData)
        } else if let assetId = photo.originalAssetIdentifier {
            // Load from Photos library
            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
            if let asset = fetchResult.firstObject {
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
                }
            }
        }
    }
}

struct PhotoDetailView: View {
    let photo: Photo
    @Environment(\.dismiss) private var dismiss
    @State private var fullImage: UIImage?

    var body: some View {
        NavigationView {
            VStack {
                if let image = fullImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    ProgressView("Loading photo...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(Color.black)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .task {
            loadFullImage()
        }
    }

    private func loadFullImage() {
        guard let assetId = photo.originalAssetIdentifier else {
            if let thumbnailData = photo.thumbnailData {
                fullImage = UIImage(data: thumbnailData)
            }
            return
        }

        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
        guard let asset = fetchResult.firstObject else { return }

        let manager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = false
        options.isNetworkAccessAllowed = true

        manager.requestImage(
            for: asset,
            targetSize: PHImageManagerMaximumSize,
            contentMode: .aspectFit,
            options: options
        ) { image, _ in
            self.fullImage = image
        }
    }
}
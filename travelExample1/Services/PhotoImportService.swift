import Foundation
import Photos
import PhotosUI
import SwiftUI
import SwiftData
import CoreLocation

@MainActor
class PhotoImportService: ObservableObject {
    @Published var isImporting = false
    @Published var importProgress: Double = 0.0
    @Published var importStatus = ""
    @Published var importedPhotosCount = 0
    @Published var totalPhotosToImport = 0

    private let modelContext: ModelContext
    private let placeClusteringDistance: Double = 500 // meters

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func importPhotos(from items: [PhotosPickerItem]) async {
        isImporting = true
        importProgress = 0.0
        importedPhotosCount = 0
        totalPhotosToImport = items.count
        importStatus = "Starting import..."

        var importedPhotos: [Photo] = []

        for (index, item) in items.enumerated() {
            importStatus = "Processing photo \(index + 1) of \(totalPhotosToImport)..."
            importProgress = Double(index) / Double(totalPhotosToImport)

            if let photo = await extractPhotoData(from: item) {
                importedPhotos.append(photo)
                modelContext.insert(photo)
                importedPhotosCount += 1
            }
        }

        // Process places after all photos are imported
        if !importedPhotos.isEmpty {
            importStatus = "Identifying places..."
            await processPlaces(for: importedPhotos)
        }

        importProgress = 1.0
        importStatus = "Import complete! \(importedPhotosCount) photos imported."

        // Save context
        try? modelContext.save()

        // Reset after a delay
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            isImporting = false
            importStatus = ""
        }
    }

    private func extractPhotoData(from item: PhotosPickerItem) async -> Photo? {
        // Get the asset identifier
        guard let assetIdentifier = item.itemIdentifier else { return nil }

        // Fetch the PHAsset to get metadata
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil)
        guard let asset = fetchResult.firstObject else { return nil }

        // Create photo object with basic info
        let photo = Photo(
            dateTaken: asset.creationDate ?? Date(),
            originalAssetIdentifier: assetIdentifier
        )

        // Extract location data
        if let location = asset.location {
            photo.latitude = location.coordinate.latitude
            photo.longitude = location.coordinate.longitude
            photo.altitude = location.altitude
        }

        // Get thumbnail data
        if let thumbnailData = await loadThumbnail(from: item) {
            photo.thumbnailData = thumbnailData
        }

        // Extract additional metadata if available
        await extractDetailedMetadata(for: photo, from: asset)

        return photo
    }

    private func loadThumbnail(from item: PhotosPickerItem) async -> Data? {
        guard let data = try? await item.loadTransferable(type: Data.self) else { return nil }

        // Create thumbnail from the full image
        guard let uiImage = UIImage(data: data) else { return nil }

        let thumbnailSize = CGSize(width: 200, height: 200)
        let renderer = UIGraphicsImageRenderer(size: thumbnailSize)

        let thumbnail = renderer.image { context in
            uiImage.draw(in: CGRect(origin: .zero, size: thumbnailSize))
        }

        return thumbnail.jpegData(compressionQuality: 0.7)
    }

    private func extractDetailedMetadata(for photo: Photo, from asset: PHAsset) async {
        // Request image data to get EXIF
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        options.isNetworkAccessAllowed = true

        await withCheckedContinuation { continuation in
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
                if let data = data,
                   let source = CGImageSourceCreateWithData(data as CFData, nil),
                   let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] {

                    // Extract EXIF data
                    if let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] {
                        // Camera make and model
                        if let tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] {
                            photo.cameraMake = tiff[kCGImagePropertyTIFFMake as String] as? String
                            photo.cameraModel = tiff[kCGImagePropertyTIFFModel as String] as? String
                        }

                        // Lens information
                        photo.lensMake = exif[kCGImagePropertyExifLensMake as String] as? String
                        photo.lensModel = exif[kCGImagePropertyExifLensModel as String] as? String
                    }

                    // File size
                    photo.fileSize = Int64(data.count)
                }

                continuation.resume()
            }
        }
    }

    private func processPlaces(for photos: [Photo]) async {
        let photosWithLocation = photos.filter { $0.hasLocation }
        guard !photosWithLocation.isEmpty else { return }

        // Fetch existing places
        let descriptor = FetchDescriptor<Place>()
        let existingPlaces = (try? modelContext.fetch(descriptor)) ?? []

        for photo in photosWithLocation {
            guard let photoLat = photo.latitude,
                  let photoLon = photo.longitude else { continue }

            // Check if photo belongs to an existing place
            var belongsToPlace: Place?

            for place in existingPlaces {
                let distance = Place.distanceBetween(
                    place1: place,
                    place2: Place(name: "", latitude: photoLat, longitude: photoLon)
                )

                if distance <= placeClusteringDistance {
                    belongsToPlace = place
                    break
                }
            }

            if let place = belongsToPlace {
                // Add photo to existing place
                place.addPhoto(photo)
            } else {
                // Create new place
                let newPlace = await createPlace(for: photo, at: photoLat, longitude: photoLon)
                modelContext.insert(newPlace)
                newPlace.addPhoto(photo)
            }
        }
    }

    private func createPlace(for photo: Photo, at latitude: Double, longitude: Double) async -> Place {
        let place = Place(
            name: "Unknown Location",
            latitude: latitude,
            longitude: longitude,
            firstVisitDate: photo.dateTaken
        )

        // Reverse geocode to get place name
        await reverseGeocode(place: place)

        return place
    }

    private func reverseGeocode(place: Place) async {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: place.latitude, longitude: place.longitude)

        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)

            if let placemark = placemarks.first {
                // Update place with geocoded information
                place.name = placemark.name ?? placemark.locality ?? "Unknown Location"
                place.streetAddress = placemark.thoroughfare
                place.city = placemark.locality
                place.state = placemark.administrativeArea
                place.country = placemark.country
                place.postalCode = placemark.postalCode
            }
        } catch {
            print("Geocoding error: \(error)")
            // Keep the default "Unknown Location" name
        }
    }
}
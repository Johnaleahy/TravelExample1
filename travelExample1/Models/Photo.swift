import Foundation
import SwiftData
import CoreLocation

@Model
final class Photo {
    // Basic photo information
    var id: UUID
    var thumbnailData: Data?
    var originalAssetIdentifier: String? // PHAsset identifier for full image access

    // Metadata from EXIF
    var dateTaken: Date
    var latitude: Double?
    var longitude: Double?
    var altitude: Double?

    // Camera information
    var cameraMake: String?
    var cameraModel: String?
    var lensMake: String?
    var lensModel: String?

    // File information
    var originalFilename: String?
    var fileSize: Int64?

    // Relationships
    var place: Place?

    // Computed property for location
    var coordinate: CLLocationCoordinate2D? {
        guard let latitude = latitude, let longitude = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(
        dateTaken: Date,
        originalAssetIdentifier: String? = nil,
        thumbnailData: Data? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        altitude: Double? = nil
    ) {
        self.id = UUID()
        self.dateTaken = dateTaken
        self.originalAssetIdentifier = originalAssetIdentifier
        self.thumbnailData = thumbnailData
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
    }
}

// MARK: - Helper Methods
extension Photo {
    var hasLocation: Bool {
        return latitude != nil && longitude != nil
    }

    func distanceFrom(latitude: Double, longitude: Double) -> Double? {
        guard let photoLat = self.latitude, let photoLon = self.longitude else { return nil }

        let photoLocation = CLLocation(latitude: photoLat, longitude: photoLon)
        let otherLocation = CLLocation(latitude: latitude, longitude: longitude)

        return photoLocation.distance(from: otherLocation)
    }
}
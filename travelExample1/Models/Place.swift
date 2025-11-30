import Foundation
import SwiftData
import CoreLocation

@Model
final class Place {
    // Basic place information
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double

    // Address components from reverse geocoding
    var streetAddress: String?
    var city: String?
    var state: String?
    var country: String?
    var postalCode: String?

    // Visit information
    var firstVisitDate: Date
    var lastVisitDate: Date
    var visitCount: Int

    // Relationships
    @Relationship(deleteRule: .cascade, inverse: \Photo.place)
    var photos: [Photo]

    // Computed properties
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var fullAddress: String {
        let components = [streetAddress, city, state, country].compactMap { $0 }
        return components.isEmpty ? "Unknown Location" : components.joined(separator: ", ")
    }

    var dateRange: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        if Calendar.current.isDate(firstVisitDate, inSameDayAs: lastVisitDate) {
            return formatter.string(from: firstVisitDate)
        } else {
            return "\(formatter.string(from: firstVisitDate)) - \(formatter.string(from: lastVisitDate))"
        }
    }

    init(
        name: String,
        latitude: Double,
        longitude: Double,
        firstVisitDate: Date = Date()
    ) {
        self.id = UUID()
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.firstVisitDate = firstVisitDate
        self.lastVisitDate = firstVisitDate
        self.visitCount = 1
        self.photos = []
    }
}

// MARK: - Helper Methods
extension Place {
    func updateVisitDates(from photos: [Photo]) {
        guard !photos.isEmpty else { return }

        let dates = photos.map { $0.dateTaken }.sorted()
        if let firstDate = dates.first {
            firstVisitDate = firstDate
        }
        if let lastDate = dates.last {
            lastVisitDate = lastDate
        }
    }

    func addPhoto(_ photo: Photo) {
        photos.append(photo)
        photo.place = self

        // Update visit dates
        if photo.dateTaken < firstVisitDate {
            firstVisitDate = photo.dateTaken
        }
        if photo.dateTaken > lastVisitDate {
            lastVisitDate = photo.dateTaken
        }
    }

    static func distanceBetween(place1: Place, place2: Place) -> Double {
        let location1 = CLLocation(latitude: place1.latitude, longitude: place1.longitude)
        let location2 = CLLocation(latitude: place2.latitude, longitude: place2.longitude)
        return location1.distance(from: location2)
    }
}
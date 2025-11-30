import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var places: [Place]
    @Query private var photos: [Photo]

    // Computed statistics
    var totalPlaces: Int { places.count }
    var totalPhotos: Int { photos.count }
    var photosWithLocation: Int { photos.filter { $0.hasLocation }.count }
    var photosWithoutLocation: Int { photos.filter { !$0.hasLocation }.count }

    var mostVisitedPlace: Place? {
        places.max(by: { $0.photos.count < $1.photos.count })
    }

    var countriesVisited: Set<String> {
        Set(places.compactMap { $0.country })
    }

    var photosByMonth: [(month: String, count: Int)] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"

        let grouped = Dictionary(grouping: photos) { photo in
            formatter.string(from: photo.dateTaken)
        }

        return grouped.map { (month: $0.key, count: $0.value.count) }
            .sorted { photo1, photo2 in
                let date1 = formatter.date(from: photo1.month) ?? Date()
                let date2 = formatter.date(from: photo2.month) ?? Date()
                return date1 < date2
            }
            .suffix(12) // Last 12 months
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Overview cards
                    overviewSection

                    // Location stats
                    locationStatsSection

                    // Top places
                    if !places.isEmpty {
                        topPlacesSection
                    }

                    // Photo timeline chart
                    if !photosByMonth.isEmpty {
                        photoTimelineSection
                    }
                }
                .padding()
            }
            .navigationTitle("Statistics")
        }
    }

    private var overviewSection: some View {
        VStack(spacing: 15) {
            HStack(spacing: 15) {
                StatCard(
                    title: "Total Places",
                    value: "\(totalPlaces)",
                    icon: "map",
                    color: .blue
                )

                StatCard(
                    title: "Total Photos",
                    value: "\(totalPhotos)",
                    icon: "photo.stack",
                    color: .green
                )
            }

            HStack(spacing: 15) {
                StatCard(
                    title: "Countries",
                    value: "\(countriesVisited.count)",
                    icon: "globe",
                    color: .purple
                )

                StatCard(
                    title: "With Location",
                    value: "\(photosWithLocation)",
                    icon: "location.fill",
                    color: .orange
                )
            }
        }
    }

    private var locationStatsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Location Data")
                .font(.headline)

            VStack(spacing: 8) {
                LocationDataRow(
                    label: "Photos with GPS",
                    count: photosWithLocation,
                    total: totalPhotos,
                    color: .green
                )

                LocationDataRow(
                    label: "Photos without GPS",
                    count: photosWithoutLocation,
                    total: totalPhotos,
                    color: .gray
                )
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }

    private var topPlacesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Top Places")
                .font(.headline)

            VStack(spacing: 0) {
                ForEach(places.sorted(by: { $0.photos.count > $1.photos.count }).prefix(5)) { place in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                                .font(.subheadline)
                                .lineLimit(1)
                            Text("\(place.city ?? place.country ?? "")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Text("\(place.photos.count) photos")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal)

                    if place != places.sorted(by: { $0.photos.count > $1.photos.count }).prefix(5).last {
                        Divider()
                            .padding(.leading)
                    }
                }
            }
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }

    private var photoTimelineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Photo Timeline")
                .font(.headline)

            Chart(photosByMonth, id: \.month) { data in
                BarMark(
                    x: .value("Month", data.month),
                    y: .value("Photos", data.count)
                )
                .foregroundStyle(Color.blue)
            }
            .frame(height: 200)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Spacer()
            }

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.title)
                .fontWeight(.bold)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct LocationDataRow: View {
    let label: String
    let count: Int
    let total: Int
    let color: Color

    var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.subheadline)
                Spacer()
                Text("\(count)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color(.systemGray4))
                        .frame(height: 4)
                        .cornerRadius(2)

                    Rectangle()
                        .fill(color)
                        .frame(width: geometry.size.width * percentage, height: 4)
                        .cornerRadius(2)
                }
            }
            .frame(height: 4)

            Text("\(Int(percentage * 100))%")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
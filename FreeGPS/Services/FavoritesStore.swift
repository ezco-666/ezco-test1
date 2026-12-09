import Foundation
import CoreLocation
import Observation

@Observable
final class FavoritesStore {
    private(set) var favorites: [FavoriteLocation] = []

    private let storageURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = appSupport.appendingPathComponent("FreeGPS", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.storageURL = folder.appendingPathComponent("favorites.json")
        load()
    }

    func add(name: String, subtitle: String = "", coordinate: CLLocationCoordinate2D, iconName: String = "mappin.circle.fill") {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Gespeicherter Ort" : trimmed
        let item = FavoriteLocation(
            name: finalName,
            subtitle: subtitle,
            coordinate: coordinate,
            iconName: iconName
        )
        favorites.insert(item, at: 0)
        save()
    }

    func update(_ favorite: FavoriteLocation, name: String, subtitle: String, iconName: String) {
        guard let idx = favorites.firstIndex(where: { $0.id == favorite.id }) else { return }
        favorites[idx].name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? favorites[idx].name
            : name.trimmingCharacters(in: .whitespacesAndNewlines)
        favorites[idx].subtitle = subtitle
        favorites[idx].iconName = iconName
        save()
    }

    func delete(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        save()
    }

    func delete(id: UUID) {
        favorites.removeAll { $0.id == id }
        save()
    }

    func isFavorited(_ coordinate: CLLocationCoordinate2D, tolerance: Double = 0.0002) -> Bool {
        favorites.contains {
            abs($0.latitude - coordinate.latitude) < tolerance &&
            abs($0.longitude - coordinate.longitude) < tolerance
        }
    }

    func restoreDefaults() {
        favorites = Self.defaultFavorites
        save()
    }

    private func load() {
        if let data = try? Data(contentsOf: storageURL),
           let decoded = try? JSONDecoder().decode([FavoriteLocation].self, from: data) {
            self.favorites = decoded
        } else {
            self.favorites = Self.defaultFavorites
            save()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(favorites) {
            try? data.write(to: storageURL, options: [.atomic])
        }
    }

    static let defaultFavorites: [FavoriteLocation] = [
        FavoriteLocation(
            name: "Brandenburger Tor",
            subtitle: "Berlin, Deutschland",
            coordinate: CLLocationCoordinate2D(latitude: 52.516275, longitude: 13.377704),
            iconName: "building.columns.fill"
        ),
        FavoriteLocation(
            name: "Marienplatz",
            subtitle: "München, Deutschland",
            coordinate: CLLocationCoordinate2D(latitude: 48.137393, longitude: 11.575448),
            iconName: "star.fill"
        ),
        FavoriteLocation(
            name: "Elbphilharmonie",
            subtitle: "Hamburg, Deutschland",
            coordinate: CLLocationCoordinate2D(latitude: 53.541329, longitude: 9.984131),
            iconName: "water.waves"
        ),
        FavoriteLocation(
            name: "Eiffelturm",
            subtitle: "Paris, Frankreich",
            coordinate: CLLocationCoordinate2D(latitude: 48.858370, longitude: 2.294481),
            iconName: "sparkles"
        ),
        FavoriteLocation(
            name: "Tokyo Station",
            subtitle: "Tokio, Japan",
            coordinate: CLLocationCoordinate2D(latitude: 35.681236, longitude: 139.767125),
            iconName: "tram.fill"
        )
    ]
}

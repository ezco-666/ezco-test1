import Foundation
import CoreLocation
import Observation

@Observable
final class HistoryStore {
    private(set) var entries: [LocationHistoryEntry] = []

    private let storageURL: URL
    private let maxEntries = 100

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = appSupport.appendingPathComponent("FreeGPS", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.storageURL = folder.appendingPathComponent("history.json")
        load()
    }

    func record(coordinate: CLLocationCoordinate2D, title: String, source: LocationSource) {
        if let latest = entries.first,
           abs(latest.latitude - coordinate.latitude) < 0.00001,
           abs(latest.longitude - coordinate.longitude) < 0.00001 {
            return
        }

        let entry = LocationHistoryEntry(
            title: title.isEmpty ? CoordinateFormatter.formatDecimal(coordinate, precision: 4) : title,
            coordinate: coordinate,
            source: source
        )
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        save()
    }

    func delete(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    func delete(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        save()
    }

    func clearAll() {
        entries.removeAll()
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode([LocationHistoryEntry].self, from: data) else {
            return
        }
        self.entries = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: storageURL, options: [.atomic])
        }
    }
}

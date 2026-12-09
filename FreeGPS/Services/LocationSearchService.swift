import Foundation
import MapKit
import Observation

@Observable
final class LocationSearchService: NSObject, MKLocalSearchCompleterDelegate {
    var query: String = "" {
        didSet {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                suggestions = []
                completer.queryFragment = ""
            } else {
                completer.queryFragment = trimmed
            }
        }
    }

    private(set) var suggestions: [MKLocalSearchCompletion] = []
    private(set) var isSearching: Bool = false
    var searchError: String?

    @ObservationIgnored private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest, .query]
    }

    func clear() {
        query = ""
        suggestions = []
        searchError = nil
    }

    func resolve(completion: MKLocalSearchCompletion) async -> (CLLocationCoordinate2D, String)? {
        let request = MKLocalSearch.Request(completion: completion)
        return await performSearch(request: request, fallbackTitle: completion.title)
    }

    func searchDirect(text: String) async -> (CLLocationCoordinate2D, String)? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        return await performSearch(request: request, fallbackTitle: trimmed)
    }

    @MainActor
    private func performSearch(request: MKLocalSearch.Request, fallbackTitle: String) async -> (CLLocationCoordinate2D, String)? {
        isSearching = true
        searchError = nil
        defer { isSearching = false }

        do {
            let search = MKLocalSearch(request: request)
            let response = try await search.start()
            guard let item = response.mapItems.first else {
                searchError = "Kein Ort für „\(fallbackTitle)“ gefunden."
                return nil
            }
            let coord = item.placemark.coordinate
            let parts = [item.name, item.placemark.locality, item.placemark.country]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
            let uniqueTitle = Array(NSOrderedSet(array: parts))
                .compactMap { $0 as? String }
                .joined(separator: ", ")
            return (coord, uniqueTitle.isEmpty ? fallbackTitle : uniqueTitle)
        } catch {
            searchError = "Suche fehlgeschlagen: \(error.localizedDescription)"
            return nil
        }
    }

    // MARK: - MKLocalSearchCompleterDelegate
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        DispatchQueue.main.async {
            self.suggestions = Array(completer.results.prefix(8))
        }
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.suggestions = []
        }
    }
}

import Foundation
import CoreLocation
import MapKit
import SwiftUI
import Observation
import UIKit

@MainActor
@Observable
final class GPSSimulationEngine {
    // MARK: - Mode & State
    var mode: SimulationMode = .singlePoint
    private(set) var state: SimulationState = .idle

    // MARK: - Target & Active Simulated Location
    var selectedTargetCoordinate: CLLocationCoordinate2D = CLLocationCoordinate2D(
        latitude: 52.516275,
        longitude: 13.377704
    )
    var selectedTargetTitle: String = "Brandenburger Tor, Berlin"

    private(set) var simulatedCoordinate: CLLocationCoordinate2D?
    private(set) var simulatedTitle: String = "Kein virtueller Standort"
    private(set) var simulatedAltitude: Double = 36.0
    private(set) var simulatedBearing: Double = 0.0

    // MARK: - Route & Speed Settings
    var speedKmh: Double = 20.0
    var loopMode: RouteLoopMode = .once
    var naturalDriftEnabled: Bool = false

    private(set) var waypoints: [RouteWaypoint] = []
    private(set) var routeProgress: Double = 0.0
    private(set) var totalRouteDistanceMeters: Double = 0.0
    private(set) var traveledDistanceMeters: Double = 0.0
    private(set) var isCalculatingRoadRoute: Bool = false
    private var isReversingInPingPong: Bool = false

    // MARK: - Camera & UI Feedback
    var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 52.516275, longitude: 13.377704),
            span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
        )
    )
    var toastMessage: String?
    var errorMessage: String?

    var onLocationCommitted: ((CLLocationCoordinate2D, String, LocationSource) -> Void)?

    @ObservationIgnored private var simulationTask: Task<Void, Never>?
    @ObservationIgnored private var segmentDistances: [Double] = []
    @ObservationIgnored private var cumulativeDistances: [Double] = [0]

    static let bundledSamples: [BundledGPXSample] = [
        BundledGPXSample(
            id: "berlin",
            title: "Berlin Mitte Sightseeing",
            subtitle: "Brandenburger Tor → Reichstag → Alexanderplatz",
            fileName: "Berlin_Mitte"
        ),
        BundledGPXSample(
            id: "muenchen",
            title: "München Englischer Garten",
            subtitle: "Marienplatz → Odeonsplatz → Chinesischer Turm",
            fileName: "Muenchen_Englischer_Garten"
        ),
        BundledGPXSample(
            id: "hamburg",
            title: "Hamburg Hafenpromenade",
            subtitle: "Elbphilharmonie → Landungsbrücken → Fischmarkt",
            fileName: "Hamburg_Hafen"
        )
    ]

    // MARK: - Selection & Teleport
    func selectTarget(
        _ coordinate: CLLocationCoordinate2D,
        title: String? = nil,
        moveCamera: Bool = false
    ) {
        selectedTargetCoordinate = coordinate
        if let title, !title.isEmpty {
            selectedTargetTitle = title
        } else {
            selectedTargetTitle = CoordinateFormatter.formatDecimal(coordinate, precision: 4)
        }

        if moveCamera {
            focusCamera(on: coordinate)
        }
    }

    func focusCamera(on coordinate: CLLocationCoordinate2D, spanDelta: Double = 0.025) {
        withAnimation(.easeInOut(duration: 0.45)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: spanDelta, longitudeDelta: spanDelta)
                )
            )
        }
    }

    func teleport(
        to coordinate: CLLocationCoordinate2D? = nil,
        title: String? = nil,
        source: LocationSource = .mapTap,
        focusMap: Bool = false
    ) {
        stopSimulationLoopOnly()
        let target = coordinate ?? selectedTargetCoordinate
        let resolvedTitle = (title?.isEmpty == false ? title! : nil)
            ?? (coordinate == nil ? selectedTargetTitle : CoordinateFormatter.formatDecimal(target, precision: 4))

        selectedTargetCoordinate = target
        selectedTargetTitle = resolvedTitle
        simulatedCoordinate = target
        simulatedTitle = resolvedTitle
        simulatedBearing = 0
        state = .teleported

        if focusMap {
            focusCamera(on: target)
        }

        triggerHaptic(.medium)
        onLocationCommitted?(target, resolvedTitle, source)
        showToast("Virtueller In-App-Standort gesetzt")
    }

    func resetVirtualLocation(realCoordinate: CLLocationCoordinate2D? = nil) {
        stopSimulationLoopOnly()
        state = .idle
        simulatedCoordinate = nil
        simulatedTitle = "Kein virtueller Standort"
        simulatedBearing = 0
        routeProgress = 0
        traveledDistanceMeters = 0

        if let realCoordinate {
            focusCamera(on: realCoordinate)
        }
        triggerHaptic(.light)
        showToast("Virtueller Standort zurückgesetzt")
    }

    // MARK: - Waypoint & Route Management
    func addWaypoint(_ coordinate: CLLocationCoordinate2D, name: String? = nil) {
        let index = waypoints.count + 1
        let label = (name?.isEmpty == false) ? name! : "Wegpunkt \(index)"
        waypoints.append(RouteWaypoint(name: label, coordinate: coordinate))
        rebuildRouteMetrics()
        triggerHaptic(.light)
    }

    func removeWaypoint(at offsets: IndexSet) {
        waypoints.remove(atOffsets: offsets)
        rebuildRouteMetrics()
        if waypoints.count < 2 && (state == .running || state == .paused) {
            stopRouteSimulation()
        }
    }

    func moveWaypoints(from source: IndexSet, to destination: Int) {
        waypoints.move(fromOffsets: source, toOffset: destination)
        rebuildRouteMetrics()
    }

    func clearWaypoints() {
        stopRouteSimulation()
        waypoints.removeAll()
        rebuildRouteMetrics()
    }

    func startOrResumeRouteSimulation() {
        if state == .paused, waypoints.count >= 2 {
            state = .running
            startSimulationLoop()
            triggerHaptic(.medium)
            return
        }

        guard waypoints.count >= 2 else {
            errorMessage = "Bitte fügen Sie mindestens 2 Wegpunkte hinzu oder importieren Sie eine GPX-Route."
            return
        }

        mode = .route
        rebuildRouteMetrics()
        traveledDistanceMeters = 0
        routeProgress = 0
        isReversingInPingPong = false

        if let first = waypoints.first {
            simulatedCoordinate = first.coordinate
            simulatedAltitude = first.altitude
            simulatedTitle = first.name
            onLocationCommitted?(first.coordinate, "Route: \(first.name)", .route)
            focusCamera(on: first.coordinate)
        }

        state = .running
        startSimulationLoop()
        triggerHaptic(.medium)
        showToast("In-App Routen-Simulation gestartet")
    }

    func pauseRouteSimulation() {
        guard state == .running else { return }
        stopSimulationLoopOnly()
        state = .paused
        triggerHaptic(.light)
    }

    func stopRouteSimulation() {
        stopSimulationLoopOnly()
        if state == .running || state == .paused {
            if let current = simulatedCoordinate {
                state = .teleported
                selectedTargetCoordinate = current
            } else {
                state = .idle
            }
        }
        triggerHaptic(.light)
    }

    func seekRoute(progress: Double) {
        let clamped = min(max(progress, 0.0), 1.0)
        routeProgress = clamped
        traveledDistanceMeters = totalRouteDistanceMeters * clamped
        updateSimulatedPointAtDistance(traveledDistanceMeters)
    }

    var remainingDistanceMeters: Double {
        max(0, totalRouteDistanceMeters - traveledDistanceMeters)
    }

    var estimatedRemainingSeconds: TimeInterval {
        let speedMetersPerSec = max(speedKmh, 0.1) / 3.6
        return remainingDistanceMeters / speedMetersPerSec
    }

    // MARK: - Road Snapping via Public MKDirections
    func calculateRoadRoute(transportType: MKDirectionsTransportType) async {
        guard waypoints.count >= 2 else {
            errorMessage = "Mindestens 2 Wegpunkte erforderlich, um eine Straßenroute zu berechnen."
            return
        }

        isCalculatingRoadRoute = true
        defer { isCalculatingRoadRoute = false }

        var detailedPoints: [RouteWaypoint] = []
        let sourceWaypoints = waypoints

        do {
            for idx in 0..<(sourceWaypoints.count - 1) {
                let start = sourceWaypoints[idx]
                let end = sourceWaypoints[idx + 1]

                let request = MKDirections.Request()
                request.source = MKMapItem(placemark: MKPlacemark(coordinate: start.coordinate))
                request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end.coordinate))
                request.transportType = transportType

                let directions = MKDirections(request: request)
                let response = try await directions.calculate()

                if let route = response.routes.first {
                    let coords = route.polyline.allCoordinates
                    let sampled = downsampleCoordinates(coords, maxStepCount: 180)
                    for (subIdx, coord) in sampled.enumerated() {
                        if idx > 0 && subIdx == 0 { continue }
                        let label: String
                        if subIdx == 0 {
                            label = start.name
                        } else if idx == sourceWaypoints.count - 2 && subIdx == sampled.count - 1 {
                            label = end.name
                        } else {
                            label = "Routenpunkt"
                        }
                        detailedPoints.append(RouteWaypoint(name: label, coordinate: coord))
                    }
                } else {
                    if idx == 0 { detailedPoints.append(start) }
                    detailedPoints.append(end)
                }
            }

            if detailedPoints.count >= 2 {
                waypoints = detailedPoints
                rebuildRouteMetrics()
                showToast("Straßenroute berechnet (\(detailedPoints.count) Punkte)")
            }
        } catch {
            errorMessage = "Straßenroute konnte nicht berechnet werden: \(error.localizedDescription)"
        }
    }

    // MARK: - GPX Import / Export
    func importGPX(from url: URL) {
        do {
            let parsed = try GPXParser.parse(url: url)
            applyImportedWaypoints(parsed, sourceName: url.deletingPathExtension().lastPathComponent)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadBundledGPX(_ sample: BundledGPXSample) {
        guard let url = Bundle.main.url(forResource: sample.fileName, withExtension: "gpx") else {
            errorMessage = "Die integrierte GPX-Datei \(sample.fileName).gpx wurde im App-Bundle nicht gefunden."
            return
        }
        do {
            let parsed = try GPXParser.parse(url: url)
            applyImportedWaypoints(parsed, sourceName: sample.title)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func buildGPXExportDocument() -> GPXFileDocument {
        let title = mode == .route && !waypoints.isEmpty
            ? "FreeGPS Route"
            : selectedTargetTitle
        let activeCoord = simulatedCoordinate ?? selectedTargetCoordinate
        let xml = GPXExporter.generateGPX(
            name: title,
            waypoints: mode == .route ? waypoints : [],
            singleCoordinate: activeCoord
        )
        return GPXFileDocument(xmlContent: xml)
    }

    private func applyImportedWaypoints(_ parsed: [RouteWaypoint], sourceName: String) {
        stopSimulationLoopOnly()
        if parsed.count == 1, let single = parsed.first {
            mode = .singlePoint
            waypoints = parsed
            rebuildRouteMetrics()
            teleport(to: single.coordinate, title: single.name, source: .gpx, focusMap: true)
        } else {
            mode = .route
            waypoints = parsed
            rebuildRouteMetrics()
            if let first = parsed.first {
                selectedTargetCoordinate = first.coordinate
                selectedTargetTitle = sourceName
                simulatedCoordinate = first.coordinate
                simulatedTitle = sourceName
                state = .teleported
                focusCamera(on: first.coordinate, spanDelta: 0.05)
                onLocationCommitted?(first.coordinate, "GPX: \(sourceName)", .gpx)
            }
            showToast("GPX geladen (\(parsed.count) Punkte)")
        }
    }

    // MARK: - Private Simulation Loop & Geodesy
    private func startSimulationLoop() {
        stopSimulationLoopOnly()
        let tickInterval: TimeInterval = 0.2 // 5 Hz smooth updates

        simulationTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, !Task.isCancelled else { break }
                self.advanceSimulation(deltaSeconds: tickInterval)
            }
        }
    }

    private func stopSimulationLoopOnly() {
        simulationTask?.cancel()
        simulationTask = nil
    }

    private func advanceSimulation(deltaSeconds: TimeInterval) {
        guard state == .running, totalRouteDistanceMeters > 0 else { return }

        let speedMetersPerSec = max(speedKmh, 0.5) / 3.6
        let stepMeters = speedMetersPerSec * deltaSeconds

        if isReversingInPingPong {
            traveledDistanceMeters -= stepMeters
            if traveledDistanceMeters <= 0 {
                traveledDistanceMeters = 0
                isReversingInPingPong = false
            }
        } else {
            traveledDistanceMeters += stepMeters
            if traveledDistanceMeters >= totalRouteDistanceMeters {
                switch loopMode {
                case .once:
                    traveledDistanceMeters = totalRouteDistanceMeters
                    updateSimulatedPointAtDistance(traveledDistanceMeters)
                    stopSimulationLoopOnly()
                    state = .teleported
                    showToast("Zielpunkt der Route erreicht")
                    return
                case .loop:
                    traveledDistanceMeters = traveledDistanceMeters.truncatingRemainder(dividingBy: totalRouteDistanceMeters)
                case .pingPong:
                    traveledDistanceMeters = totalRouteDistanceMeters
                    isReversingInPingPong = true
                }
            }
        }

        routeProgress = totalRouteDistanceMeters > 0 ? traveledDistanceMeters / totalRouteDistanceMeters : 0
        updateSimulatedPointAtDistance(traveledDistanceMeters)
    }

    private func updateSimulatedPointAtDistance(_ distance: Double) {
        guard waypoints.count >= 2 else { return }

        let clamped = min(max(distance, 0), totalRouteDistanceMeters)
        for index in 0..<(waypoints.count - 1) {
            let startDist = cumulativeDistances[index]
            let endDist = cumulativeDistances[index + 1]
            if clamped <= endDist || index == waypoints.count - 2 {
                let segLength = max(endDist - startDist, 0.0001)
                let fraction = min(max((clamped - startDist) / segLength, 0), 1)
                let p1 = waypoints[index]
                let p2 = waypoints[index + 1]

                var interpolated = interpolateCoordinate(from: p1.coordinate, to: p2.coordinate, fraction: fraction)
                if naturalDriftEnabled {
                    interpolated = applyMicroDrift(to: interpolated)
                }

                simulatedCoordinate = interpolated
                simulatedAltitude = p1.altitude + (p2.altitude - p1.altitude) * fraction
                simulatedBearing = isReversingInPingPong
                    ? bearingDegrees(from: p2.coordinate, to: p1.coordinate)
                    : bearingDegrees(from: p1.coordinate, to: p2.coordinate)
                simulatedTitle = p2.name
                return
            }
        }
    }

    private func rebuildRouteMetrics() {
        segmentDistances.removeAll()
        cumulativeDistances = [0]
        var total: Double = 0

        guard waypoints.count >= 2 else {
            totalRouteDistanceMeters = 0
            traveledDistanceMeters = 0
            routeProgress = 0
            return
        }

        for index in 0..<(waypoints.count - 1) {
            let locA = CLLocation(latitude: waypoints[index].latitude, longitude: waypoints[index].longitude)
            let locB = CLLocation(latitude: waypoints[index + 1].latitude, longitude: waypoints[index + 1].longitude)
            let d = locA.distance(from: locB)
            segmentDistances.append(d)
            total += d
            cumulativeDistances.append(total)
        }

        totalRouteDistanceMeters = total
        traveledDistanceMeters = min(traveledDistanceMeters, total)
        routeProgress = total > 0 ? traveledDistanceMeters / total : 0
    }

    private func interpolateCoordinate(
        from start: CLLocationCoordinate2D,
        to end: CLLocationCoordinate2D,
        fraction: Double
    ) -> CLLocationCoordinate2D {
        let lat = start.latitude + (end.latitude - start.latitude) * fraction
        let lon = start.longitude + (end.longitude - start.longitude) * fraction
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func bearingDegrees(from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D) -> Double {
        let lat1 = start.latitude * .pi / 180
        let lon1 = start.longitude * .pi / 180
        let lat2 = end.latitude * .pi / 180
        let lon2 = end.longitude * .pi / 180
        let dLon = lon2 - lon1

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let radians = atan2(y, x)
        let degrees = radians * 180 / .pi
        return (degrees + 360).truncatingRemainder(dividingBy: 360)
    }

    private func applyMicroDrift(to coord: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        let latOffset = Double.random(in: -0.000012...0.000012)
        let lonOffset = Double.random(in: -0.000012...0.000012)
        return CLLocationCoordinate2D(
            latitude: min(max(coord.latitude + latOffset, -90), 90),
            longitude: min(max(coord.longitude + lonOffset, -180), 180)
        )
    }

    private func downsampleCoordinates(_ coords: [CLLocationCoordinate2D], maxStepCount: Int) -> [CLLocationCoordinate2D] {
        guard coords.count > maxStepCount, maxStepCount > 2 else { return coords }
        let strideStep = max(1, coords.count / maxStepCount)
        var result: [CLLocationCoordinate2D] = []
        for idx in stride(from: 0, to: coords.count, by: strideStep) {
            result.append(coords[idx])
        }
        if let last = coords.last, result.last?.latitude != last.latitude || result.last?.longitude != last.longitude {
            result.append(last)
        }
        return result
    }

    private func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}

private extension MKPolyline {
    var allCoordinates: [CLLocationCoordinate2D] {
        var coords = Array(repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords.filter { CLLocationCoordinate2DIsValid($0) }
    }
}

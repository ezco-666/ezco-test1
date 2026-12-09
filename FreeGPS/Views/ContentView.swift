import SwiftUI
import MapKit
import UniformTypeIdentifiers

struct ContentView: View {
    @Binding var appearanceRaw: String

    @Environment(GPSSimulationEngine.self) private var engine
    @Environment(FavoritesStore.self) private var favoritesStore
    @Environment(HistoryStore.self) private var historyStore
    @Environment(DeviceLocationService.self) private var deviceLocation

    @State private var searchService = LocationSearchService()
    @State private var mapVisualStyle: MapVisualStyle = .standard
    @State private var isDashboardExpanded: Bool = true

    @State private var activeSheet: ActiveSheet?
    @State private var showGPXImporter: Bool = false
    @State private var showGPXExporter: Bool = false
    @State private var showSaveFavoriteAlert: Bool = false
    @State private var newFavoriteName: String = ""
    @State private var copiedFeedback: Bool = false

    enum ActiveSheet: Identifiable {
        case coordinateInput
        case favorites
        case history
        case routePlanner
        case systemLimits

        var id: Int { hashValue }
    }

    var body: some View {
        @Bindable var bindableEngine = engine

        ZStack {
            // MARK: - Interactive Full-Screen Map
            MapReader { proxy in
                Map(position: $bindableEngine.cameraPosition) {
                    // Real GPS user dot when authorized
                    UserAnnotation()

                    // Route Polyline
                    if engine.waypoints.count >= 2 {
                        MapPolyline(coordinates: engine.waypoints.map(\.coordinate))
                            .stroke(
                                LinearGradient(
                                    colors: [FreeGPSTheme.electricBlue, FreeGPSTheme.turquoise],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                            )
                    }

                    // Route Waypoint Markers
                    ForEach(Array(engine.waypoints.enumerated()), id: \.element.id) { index, waypoint in
                        Annotation(waypoint.name, coordinate: waypoint.coordinate) {
                            WaypointPinView(index: index + 1, isFirst: index == 0, isLast: index == engine.waypoints.count - 1)
                        }
                    }

                    // Target Pin (when not identical to active simulated position)
                    if shouldShowTargetMarker {
                        Annotation("Zielpunkt", coordinate: engine.selectedTargetCoordinate) {
                            TargetCrosshairPin()
                        }
                    }

                    // Active Virtual In-App GPS Location Marker
                    if let simCoord = engine.simulatedCoordinate {
                        Annotation("Virtueller Standort", coordinate: simCoord) {
                            SimulatedLocationBeacon(
                                isMoving: engine.state == .running,
                                bearing: engine.simulatedBearing
                            )
                        }
                    }
                }
                .mapStyle(mapVisualStyle.mapStyle)
                .mapControls {
                    MapCompass()
                    MapScaleView()
                }
                .onTapGesture { screenPoint in
                    if let coordinate = proxy.convert(screenPoint, from: .local) {
                        handleMapTap(at: coordinate)
                    }
                }
            }
            .ignoresSafeArea()

            // MARK: - Top HUD & Search
            VStack(spacing: 10) {
                TopControlsBar(
                    appearanceRaw: $appearanceRaw,
                    mapVisualStyle: $mapVisualStyle,
                    searchService: searchService,
                    onSelectSearchResult: { coord, title in
                        if engine.mode == .route {
                            engine.addWaypoint(coord, name: title)
                            engine.focusCamera(on: coord)
                        } else {
                            engine.selectTarget(coord, title: title, moveCamera: true)
                        }
                    },
                    onOpenLimits: { activeSheet = .systemLimits },
                    onCenterRealLocation: centerOnRealLocation
                )

                // Toast Notification
                if let toast = engine.toastMessage {
                    ToastBanner(message: toast)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                // Quick Saved Locations Switcher
                if !favoritesStore.favorites.isEmpty && searchService.suggestions.isEmpty {
                    QuickFavoritesStrip(
                        favorites: favoritesStore.favorites,
                        activeCoordinate: engine.simulatedCoordinate ?? engine.selectedTargetCoordinate,
                        onSelectFavorite: { favorite in
                            if engine.mode == .route {
                                engine.addWaypoint(favorite.coordinate, name: favorite.name)
                                engine.focusCamera(on: favorite.coordinate)
                            } else {
                                engine.teleport(
                                    to: favorite.coordinate,
                                    title: favorite.name,
                                    source: .favorite,
                                    focusMap: true
                                )
                            }
                        }
                    )
                }

                // Bottom GeoPort-style Dashboard
                DashboardOverlayView(
                    isExpanded: $isDashboardExpanded,
                    copiedFeedback: $copiedFeedback,
                    onCopyCoordinates: copyActiveCoordinates,
                    onSaveFavorite: {
                        newFavoriteName = engine.selectedTargetTitle
                        showSaveFavoriteAlert = true
                    },
                    onOpenCoordinates: { activeSheet = .coordinateInput },
                    onOpenFavorites: { activeSheet = .favorites },
                    onOpenHistory: { activeSheet = .history },
                    onOpenRoutePlanner: { activeSheet = .routePlanner },
                    onOpenLimits: { activeSheet = .systemLimits },
                    onImportGPX: { showGPXImporter = true },
                    onExportGPX: { showGPXExporter = true },
                    onResetVirtualLocation: {
                        engine.resetVirtualLocation(realCoordinate: deviceLocation.realLocation?.coordinate)
                    }
                )
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
            .padding(.bottom, 8)
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: engine.toastMessage)
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .coordinateInput:
                CoordinateInputSheet()
            case .favorites:
                FavoritesSheet()
            case .history:
                HistorySheet()
            case .routePlanner:
                RoutePlannerSheet(
                    onImportGPX: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showGPXImporter = true
                        }
                    },
                    onExportGPX: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showGPXExporter = true
                        }
                    }
                )
            case .systemLimits:
                SystemLimitsSheet()
            }
        }
        .fileImporter(
            isPresented: $showGPXImporter,
            allowedContentTypes: [.gpx, .xml],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let first = urls.first {
                engine.importGPX(from: first)
            }
        }
        .fileExporter(
            isPresented: $showGPXExporter,
            document: engine.buildGPXExportDocument(),
            contentType: .gpx,
            defaultFilename: "FreeGPS_Standort"
        ) { result in
            if case .failure(let error) = result {
                engine.errorMessage = "GPX-Export fehlgeschlagen: \(error.localizedDescription)"
            }
        }
        .alert("Als Favorit speichern", isPresented: $showSaveFavoriteAlert) {
            TextField("Name des Standorts", text: $newFavoriteName)
            Button("Abbrechen", role: .cancel) {}
            Button("Speichern") {
                let coord = engine.simulatedCoordinate ?? engine.selectedTargetCoordinate
                favoritesStore.add(
                    name: newFavoriteName,
                    subtitle: CoordinateFormatter.formatDecimal(coord, precision: 4),
                    coordinate: coord
                )
            }
        } message: {
            Text("Speichert die aktuell ausgewählten GPS-Koordinaten lokal auf Ihrem iPhone.")
        }
        .alert("Hinweis", isPresented: Binding(
            get: { engine.errorMessage != nil },
            set: { if !$0 { engine.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { engine.errorMessage = nil }
        } message: {
            Text(engine.errorMessage ?? "")
        }
    }

    private var shouldShowTargetMarker: Bool {
        guard let sim = engine.simulatedCoordinate else { return true }
        return abs(sim.latitude - engine.selectedTargetCoordinate.latitude) > 0.00001
            || abs(sim.longitude - engine.selectedTargetCoordinate.longitude) > 0.00001
    }

    private func handleMapTap(at coordinate: CLLocationCoordinate2D) {
        if engine.mode == .route {
            engine.addWaypoint(coordinate)
        } else {
            engine.selectTarget(coordinate, title: nil, moveCamera: false)
        }
    }

    private func centerOnRealLocation() {
        deviceLocation.requestAccessAndUpdate()
        if let real = deviceLocation.realLocation?.coordinate {
            engine.focusCamera(on: real)
        } else if let err = deviceLocation.lastError {
            engine.errorMessage = err
        }
    }

    private func copyActiveCoordinates() {
        let coord = engine.simulatedCoordinate ?? engine.selectedTargetCoordinate
        UIPasteboard.general.string = CoordinateFormatter.formatDecimal(coord, precision: 6)
        copiedFeedback = true
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            copiedFeedback = false
        }
    }
}

// MARK: - Map Annotations & Helpers
private struct SimulatedLocationBeacon: View {
    let isMoving: Bool
    let bearing: Double
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(FreeGPSTheme.turquoise.opacity(0.24))
                .frame(width: pulse ? 54 : 30, height: pulse ? 54 : 30)
                .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: pulse)

            Circle()
                .fill(FreeGPSTheme.accentGradient)
                .frame(width: 22, height: 22)
                .overlay(Circle().stroke(.white, lineWidth: 2.5))
                .shadow(color: FreeGPSTheme.turquoise.opacity(0.65), radius: 8)

            if isMoving {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(bearing))
            }
        }
        .onAppear { pulse = true }
    }
}

private struct TargetCrosshairPin: View {
    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(FreeGPSTheme.electricBlue)
                    .frame(width: 28, height: 28)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                Image(systemName: "scope")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }
            .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
        }
    }
}

private struct WaypointPinView: View {
    let index: Int
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        Text("\(index)")
            .font(.caption2.bold())
            .foregroundStyle(.white)
            .frame(width: 24, height: 24)
            .background(
                Circle().fill(
                    isFirst ? FreeGPSTheme.activeEmerald :
                        (isLast ? FreeGPSTheme.stopCoral : FreeGPSTheme.electricBlue)
                )
            )
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
            .shadow(radius: 3)
    }
}

private struct QuickFavoritesStrip: View {
    let favorites: [FavoriteLocation]
    let activeCoordinate: CLLocationCoordinate2D
    let onSelectFavorite: (FavoriteLocation) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(favorites) { fav in
                    let isSelected = abs(fav.latitude - activeCoordinate.latitude) < 0.0005
                        && abs(fav.longitude - activeCoordinate.longitude) < 0.0005

                    Button {
                        onSelectFavorite(fav)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: fav.iconName)
                                .font(.caption)
                                .foregroundStyle(isSelected ? .white : FreeGPSTheme.turquoise)
                            Text(fav.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isSelected ? .white : FreeGPSTheme.textPrimary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                Capsule().fill(FreeGPSTheme.accentGradient)
                            } else {
                                Capsule().fill(.regularMaterial)
                                    .overlay(
                                        Capsule().strokeBorder(FreeGPSTheme.turquoise.opacity(0.3), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
    }
}

private struct ToastBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(FreeGPSTheme.activeEmerald)
            Text(message)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FreeGPSTheme.textPrimary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glassPanel(cornerRadius: 99)
    }
}

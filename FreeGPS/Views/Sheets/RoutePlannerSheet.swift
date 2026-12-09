import SwiftUI
import MapKit

struct RoutePlannerSheet: View {
    let onImportGPX: () -> Void
    let onExportGPX: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(GPSSimulationEngine.self) private var engine

    var body: some View {
        @Bindable var bindableEngine = engine

        NavigationStack {
            List {
                // Status & Progress
                Section("Routen-Simulation") {
                    HStack {
                        Text("Gesamtdistanz")
                        Spacer()
                        Text(CoordinateFormatter.formatDistance(engine.totalRouteDistanceMeters))
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Geschätzte Restzeit")
                        Spacer()
                        Text(CoordinateFormatter.formatDuration(engine.estimatedRemainingSeconds))
                            .foregroundStyle(.secondary)
                    }

                    if engine.totalRouteDistanceMeters > 0 {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Fortschritt")
                                Spacer()
                                Text("\(Int((engine.routeProgress * 100).rounded())) %")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(FreeGPSTheme.turquoise)
                            }
                            Slider(
                                value: Binding(
                                    get: { engine.routeProgress },
                                    set: { engine.seekRoute(progress: $0) }
                                ),
                                in: 0...1
                            )
                            .tint(FreeGPSTheme.turquoise)
                        }
                    }

                    Picker("Wiederholung", selection: $bindableEngine.loopMode) {
                        ForEach(RouteLoopMode.allCases) { loop in
                            Text(loop.rawValue).tag(loop)
                        }
                    }

                    Toggle("Leichtes GPS-Rauschen (~1,5 m)", isOn: $bindableEngine.naturalDriftEnabled)
                }

                // Road Snapping via MKDirections
                Section("Straßenführung berechnen (MapKit)") {
                    Button {
                        Task { await engine.calculateRoadRoute(transportType: .walking) }
                    } label: {
                        Label("Fußweg über Straßen berechnen", systemImage: "figure.walk")
                    }
                    .disabled(engine.waypoints.count < 2 || engine.isCalculatingRoadRoute)

                    Button {
                        Task { await engine.calculateRoadRoute(transportType: .automobile) }
                    } label: {
                        Label("Autoroute über Straßen berechnen", systemImage: "car.fill")
                    }
                    .disabled(engine.waypoints.count < 2 || engine.isCalculatingRoadRoute)

                    if engine.isCalculatingRoadRoute {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Berechne Straßenroute…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Waypoints
                Section("Wegpunkte (\(engine.waypoints.count))") {
                    if engine.waypoints.isEmpty {
                        Text("Wechseln Sie oben auf „Route“ und tippen Sie auf die Karte, um Wegpunkte zu setzen, oder laden Sie eine GPX-Datei.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(engine.waypoints.enumerated()), id: \.element.id) { index, point in
                            HStack {
                                Text("\(index + 1).")
                                    .font(.caption.bold())
                                    .foregroundStyle(FreeGPSTheme.turquoise)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(point.name)
                                        .font(.subheadline.weight(.medium))
                                    Text(CoordinateFormatter.formatDecimal(point.coordinate, precision: 5))
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete(perform: engine.removeWaypoint)
                        .onMove(perform: engine.moveWaypoints)
                    }
                }

                // GPX Import / Export & Built-in Samples
                Section("GPX-Dateien & Beispielrouten") {
                    Button(action: onImportGPX) {
                        Label("GPX-Datei vom iPhone importieren", systemImage: "square.and.arrow.down")
                    }

                    Button(action: onExportGPX) {
                        Label("Aktuelle Route / Ort als GPX exportieren", systemImage: "square.and.arrow.up")
                    }

                    ForEach(GPSSimulationEngine.bundledSamples) { sample in
                        Button {
                            engine.loadBundledGPX(sample)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sample.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(sample.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Routenplaner & GPX")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    HStack {
                        EditButton()
                        if !engine.waypoints.isEmpty {
                            Button(role: .destructive) {
                                engine.clearWaypoints()
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                }
            }
        }
    }
}

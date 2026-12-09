import CoreLocation
import SwiftUI

struct RoutePlannerSheet: View {
    @Binding var start: CLLocationCoordinate2D?
    @Binding var end: CLLocationCoordinate2D?
    @Binding var isRouting: Bool
    var onBuild: () -> Void
    var onPlay: () -> Void
    var onImportGPX: () -> Void
    var onExportGPX: () -> Void
    var onUseDrawn: () -> Void

    @EnvironmentObject private var session: SpoofSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Straßenroute") {
                    Button("Aktuellen Pin / Standort als Start setzen") {
                        start = session.simulated ?? session.pin
                    }
                    Button("Aktuellen Pin als Ziel setzen") {
                        end = session.pin
                    }
                    LabeledContent("Start") {
                        Text(coordText(start)).font(.caption.monospaced())
                    }
                    LabeledContent("Ziel") {
                        Text(coordText(end)).font(.caption.monospaced())
                    }
                    Button {
                        onBuild()
                    } label: {
                        if isRouting {
                            ProgressView()
                        } else {
                            Label("Route über Straßen berechnen", systemImage: "road.lanes")
                        }
                    }
                    .disabled(isRouting)
                }

                Section("Starten / Zeichnen / GPX") {
                    Button {
                        onUseDrawn()
                    } label: {
                        Label("Gezeichneten Pfad von der Karte übernehmen", systemImage: "pencil.tip")
                    }
                    Button(action: onPlay) {
                        Label("Route abfahren", systemImage: "play.fill")
                    }
                    Button(action: onImportGPX) {
                        Label("GPX importieren", systemImage: "square.and.arrow.down")
                    }
                    Button(action: onExportGPX) {
                        Label("GPX exportieren", systemImage: "square.and.arrow.up")
                    }
                }

                Section {
                    Text("Routen folgen echten Straßen bzw. Fußwegen von Apple Karten für das gewählte Tempo. Eine leichte Geschwindigkeitsvariation sorgt für realistischere Bewegung.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Routen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }

    private func coordText(_ c: CLLocationCoordinate2D?) -> String {
        guard let c else { return "—" }
        return String(format: "%.5f, %.5f", c.latitude, c.longitude)
    }
}

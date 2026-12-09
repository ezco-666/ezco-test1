import SwiftUI
import CoreLocation

struct CoordinateInputSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GPSSimulationEngine.self) private var engine

    @State private var latitudeText: String = ""
    @State private var longitudeText: String = ""
    @State private var customLabel: String = ""
    @State private var combinedPasteText: String = ""
    @State private var validationError: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Schnelleingabe (Zwischenablage)") {
                    HStack {
                        TextField("z. B. 52.516275, 13.377704", text: $combinedPasteText)
                            .keyboardType(.numbersAndPunctuation)
                            .autocorrectionDisabled()

                        Button("Übernehmen") {
                            parseCombined(combinedPasteText)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button {
                        if let clip = UIPasteboard.general.string {
                            combinedPasteText = clip
                            parseCombined(clip)
                        }
                    } label: {
                        Label("Aus Zwischenablage einfügen", systemImage: "doc.on.clipboard")
                    }
                }

                Section("Einzelwerte (Dezimalgrad)") {
                    HStack {
                        Text("Breitengrad")
                        Spacer()
                        TextField("-90 bis 90", text: $latitudeText)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("Längengrad")
                        Spacer()
                        TextField("-180 bis 180", text: $longitudeText)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }

                    TextField("Bezeichnung (optional)", text: $customLabel)
                }

                if let validationError {
                    Section {
                        Label(validationError, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(FreeGPSTheme.stopCoral)
                    }
                }

                Section {
                    Button {
                        commitCoordinate(teleportNow: true)
                    } label: {
                        Label("Direkt hierhin teleportieren (In-App)", systemImage: "location.viewfinder")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(FreeGPSTheme.electricBlue)

                    Button {
                        commitCoordinate(teleportNow: false)
                    } label: {
                        Label("Auf Karte auswählen", systemImage: "mappin.and.ellipse")
                            .frame(maxWidth: .infinity)
                    }

                    if engine.mode == .route {
                        Button {
                            if let coord = validatedCoordinate() {
                                let name = customLabel.trimmingCharacters(in: .whitespacesAndNewlines)
                                engine.addWaypoint(coord, name: name.isEmpty ? nil : name)
                                engine.focusCamera(on: coord)
                                dismiss()
                            }
                        } label: {
                            Label("Als Wegpunkt zur Route hinzufügen", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .navigationTitle("Koordinaten eingeben")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
            }
            .onAppear {
                let current = engine.simulatedCoordinate ?? engine.selectedTargetCoordinate
                latitudeText = String(format: "%.6f", current.latitude)
                longitudeText = String(format: "%.6f", current.longitude)
            }
        }
    }

    private func parseCombined(_ input: String) {
        validationError = nil
        let normalized = input
            .replacingOccurrences(of: ";", with: " ")
            .replacingOccurrences(of: "|", with: " ")
        let rawParts = normalized
            .split(whereSeparator: { $0 == "," || $0.isWhitespace })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        if rawParts.count >= 2,
           let lat = parseGermanOrUSDouble(rawParts[0]),
           let lon = parseGermanOrUSDouble(rawParts[1]),
           (-90.0...90.0).contains(lat),
           (-180.0...180.0).contains(lon) {
            latitudeText = String(format: "%.6f", lat)
            longitudeText = String(format: "%.6f", lon)
        } else {
            validationError = "Format nicht erkannt. Bitte „Breitengrad, Längengrad“ angeben (z. B. 52.5162, 13.3777)."
        }
    }

    private func validatedCoordinate() -> CLLocationCoordinate2D? {
        validationError = nil
        guard let lat = parseGermanOrUSDouble(latitudeText),
              let lon = parseGermanOrUSDouble(longitudeText) else {
            validationError = "Bitte gültige Zahlen für Breiten- und Längengrad eingeben."
            return nil
        }
        guard (-90.0...90.0).contains(lat) else {
            validationError = "Breitengrad muss zwischen -90° und +90° liegen."
            return nil
        }
        guard (-180.0...180.0).contains(lon) else {
            validationError = "Längengrad muss zwischen -180° und +180° liegen."
            return nil
        }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func parseGermanOrUSDouble(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    private func commitCoordinate(teleportNow: Bool) {
        guard let coord = validatedCoordinate() else { return }
        let label = customLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = label.isEmpty ? CoordinateFormatter.formatDecimal(coord, precision: 4) : label

        if teleportNow {
            engine.mode = .singlePoint
            engine.teleport(to: coord, title: title, source: .manual, focusMap: true)
        } else {
            engine.selectTarget(coord, title: title, moveCamera: true)
        }
        dismiss()
    }
}

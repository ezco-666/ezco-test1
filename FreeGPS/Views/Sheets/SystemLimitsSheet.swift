import SwiftUI
import CoreLocation

struct SystemLimitsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GPSSimulationEngine.self) private var engine
    @Environment(DeviceLocationService.self) private var deviceLocation

    var body: some View {
        NavigationStack {
            List {
                // Live Comparison Section
                Section("Aktueller Status & Vergleich") {
                    HStack {
                        Text("Simulationsstatus")
                        Spacer()
                        Text(engine.state.badgeTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(engine.state.isVirtualActive ? FreeGPSTheme.turquoise : .secondary)
                    }

                    if let sim = engine.simulatedCoordinate {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Virtueller Standort (nur FreeGPS)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(CoordinateFormatter.formatDecimal(sim, precision: 6))
                                .font(.caption.monospaced())
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Echter iPhone-Standort (CoreLocation)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let real = deviceLocation.realLocation {
                            Text(CoordinateFormatter.formatDecimal(real.coordinate, precision: 6))
                                .font(.caption.monospaced())
                        } else {
                            Button("Echten Standort jetzt abfragen") {
                                deviceLocation.requestAccessAndUpdate()
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }
                }

                // Tier 1: What works standalone on iPhone
                Section("1. Was direkt auf dem iPhone funktioniert (ohne PC/Mac)") {
                    CapabilityRow(
                        icon: "checkmark.seal.fill",
                        color: FreeGPSTheme.activeEmerald,
                        title: "Vollständige In-App-GPS-Simulation",
                        detail: "Interaktive Weltkarte, Ortssuche, manuelle Koordinaten, Teleport, Routen-Simulation mit Straßenführung, Geschwindigkeit, GPX-Import/Export, Favoriten und Standortverlauf laufen vollständig auf dem iPhone ohne PC."
                    )
                }

                // Tier 2: System-wide via Mac/PC Developer Setup (GeoPort / Xcode)
                Section("2. Systemweite Standortänderung für andere Apps (mit Mac/PC)") {
                    CapabilityRow(
                        icon: "desktopcomputer",
                        color: FreeGPSTheme.electricBlue,
                        title: "Entwickler-Testlösung: Xcode GPX & GeoPort",
                        detail: "Um den GPS-Standort systemweit für andere Apps (z. B. Karten oder Test-Apps) auf einem unmodifizierten iPhone zu simulieren, verlangt iOS einen verbundenen Mac/PC mit Entwicklermodus und gemountetem Developer Disk Image (z. B. Xcode „Debug → Simulate Location“ oder Desktop-Tools wie GeoPort / pymobiledevice3)."
                    )

                    CapabilityRow(
                        icon: "square.and.arrow.up",
                        color: FreeGPSTheme.turquoise,
                        title: "GPX-Übergabe aus FreeGPS",
                        detail: "Sie können jeden in FreeGPS gewählten Ort oder jede Route als Standard-GPX-Datei exportieren und direkt in Xcode zur systemweiten Entwickler-Simulation laden."
                    )
                }

                // Tier 3: Jailbreak / System privileges
                Section("3. Was ohne besondere Systemrechte NICHT möglich ist") {
                    CapabilityRow(
                        icon: "lock.shield.fill",
                        color: FreeGPSTheme.warningAmber,
                        title: "Kein systemweites Spoofing aus der App-Sandbox",
                        detail: "Eine normale iOS-App läuft in Apples Sandbox und hat keinen Zugriff auf den Systemdienst locationd. Ohne Jailbreak (Systemrechte) oder ein verbundenes Desktop-Entwicklertool kann keine iOS-App den GPS-Standort anderer Apps direkt vom iPhone aus überschreiben."
                    )
                }

                // Setup Checklist
                Section("Kurzanleitung: Einrichtung") {
                    Text("1. Auf dem iPhone: Tippen Sie auf die Karte oder suchen Sie einen Ort und drücken Sie „Teleportieren“ oder starten Sie im Routen-Modus eine GPX-Fahrt.\n2. Für systemweite Tests am Mac: Exportieren Sie in FreeGPS unter „GPX → GPX exportieren“ Ihre Datei und wählen Sie diese in Xcode über „Debug → Simulate Location → Add GPX File to Project“ aus.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                }
            }
            .navigationTitle("Systemgrenzen & Einrichtung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Verstanden") { dismiss() }
                }
            }
        }
    }
}

private struct CapabilityRow: View {
    let icon: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

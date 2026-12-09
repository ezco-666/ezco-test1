import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var pairing: PairingStore
    @EnvironmentObject private var session: SpoofSession
    @Environment(\.dismiss) private var dismiss

    @State private var showImporter = false
    @State private var showPairOnDevice = false
    @State private var showNameEasterEgg = false
    @State private var tunnelIP = TunnelConfig.targetIP
    @State private var localDevVPNInstalled = LocalDevVPN.isInstalled
    @Environment(\.scenePhase) private var scenePhase

    private var supportsOnDevicePairing: Bool {
        if #available(iOS 27.0, *) { return true }
        return false
    }

    private var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? short : "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label {
                        Text(pairing.hasPairingFile ? "RPPairing-Datei installiert" : "Keine Pairing-Datei")
                    } icon: {
                        Image(systemName: pairing.hasPairingFile ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(pairing.hasPairingFile ? LocusTheme.statusGood : LocusTheme.statusWarn)
                    }

                    if supportsOnDevicePairing {
                        Button {
                            showPairOnDevice = true
                        } label: {
                            Label("Direkt auf diesem iPhone koppeln", systemImage: "iphone.gen3.radiowaves.left.and.right")
                        }
                    }

                    Button("RPPairing-Datei importieren…") { showImporter = true }
                    Button("RPPairing aus Zwischenablage einfügen") {
                        do {
                            try pairing.importPairingFromClipboard()
                        } catch {
                            session.lastError = error.localizedDescription
                        }
                    }
                    if pairing.hasPairingFile {
                        Button("Pairing-Datei entfernen", role: .destructive) {
                            try? pairing.removePairing()
                        }
                    }
                } header: {
                    Text("Entwickler-Pairing")
                } footer: {
                    Text(supportsOnDevicePairing
                         ? "Unter iOS 27 kannst du direkt auf dem iPhone ohne PC koppeln: Bestätige den 6-stelligen Code unter Einstellungen › Datenschutz & Sicherheit › Entwicklermodus. Auf älteren iOS-Versionen importiere einmalig eine RPPairing-Datei von idevice_pair (keine SideStore-.mobiledevicepairing). Bei LiveContainer: „Fix File Picker“ aktivieren oder Zwischenablage nutzen."
                         : "Importiere eine RPPairing-Datei von idevice_pair (keine normale SideStore-Lockdown-.mobiledevicepairing). Falls die Dateiauswahl in LiveContainer hakt, aktiviere „Fix File Picker“, teile die Datei an EZCO GPS oder nutze „Aus Zwischenablage einfügen“.")
                }

                Section {
                    TextField("Tunnel-IP-Adresse", text: $tunnelIP)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit {
                            TunnelConfig.setTargetIP(tunnelIP)
                        }
                    LabeledContent("Status") {
                        Text(LocalDevVPN.isConnected ? "Verbunden" : "Nicht verbunden")
                            .foregroundStyle(LocalDevVPN.isConnected ? LocusTheme.statusGood : LocusTheme.statusWarn)
                    }
                    Button("Tunnel-IP speichern") {
                        TunnelConfig.setTargetIP(tunnelIP)
                    }
                    Button {
                        if localDevVPNInstalled {
                            LocalDevVPN.openInstalled()
                        } else {
                            LocalDevVPN.openAppStore()
                        }
                    } label: {
                        Label(
                            localDevVPNInstalled ? "LocalDevVPN öffnen" : "LocalDevVPN laden (App Store)",
                            systemImage: localDevVPNInstalled ? "lock.shield.fill" : "arrow.down.app.fill"
                        )
                    }
                } header: {
                    Text("Tunnel")
                } footer: {
                    Text("Verbinde vor dem Teleportieren LocalDevVPN. Die Standard-Tunnel-IP lautet 10.7.0.1. Starte den ersten Teleport am besten im WLAN; danach läuft es auch über Mobilfunk weiter.")
                }

                Section("Datenschutz") {
                    Text("Läuft vollständig lokal auf dem iPhone. Favoriten und Verlauf bleiben lokal gespeichert. Keine Analyse-Tools, keine Konten, keine Uploads.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Über EZCO GPS") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Engine", value: "idevice DVT Location Simulation")
                    Text("EZCO GPS basiert auf dem freien Open-Source-Projekt Locus (MIT-Lizenz) und der MIT-lizenzierten idevice-FFI-Bibliothek.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        showNameEasterEgg = true
                    } label: {
                        Text("EZCO GPS — überall zu Hause.")
                            .font(.footnote.italic())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
            .navigationTitle("Einstellungen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") {
                        TunnelConfig.setTargetIP(tunnelIP)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showImporter) {
                PairingDocumentPicker(
                    onPick: { url in
                        showImporter = false
                        do {
                            try pairing.importPairing(from: url)
                        } catch {
                            session.lastError = error.localizedDescription
                        }
                    },
                    onCancel: { showImporter = false }
                )
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showPairOnDevice) {
                PairOnDeviceView()
                    .environmentObject(pairing)
            }
            .fullScreenCover(isPresented: $showNameEasterEgg) {
                LocusEasterEggView()
            }
            .onAppear {
                localDevVPNInstalled = LocalDevVPN.isInstalled
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    localDevVPNInstalled = LocalDevVPN.isInstalled
                }
            }
        }
    }
}

struct PlacesView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore
    @Environment(\.dismiss) private var dismiss

    @State private var placeToRename: SavedPlace?
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Favoriten") {
                    if session.favorites.isEmpty {
                        Text("Tippe auf das Stern-Symbol bei einem Pin, um einen Ort zu speichern.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(session.favorites) { place in
                        placeButton(place)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    session.removeFavorite(place)
                                } label: {
                                    Label("Löschen", systemImage: "trash.fill")
                                }
                                Button {
                                    placeToRename = place
                                    renameText = place.name
                                } label: {
                                    Label("Umbenennen", systemImage: "pencil")
                                }
                                .tint(.gray)
                            }
                    }
                }

                Section("Verlauf") {
                    if session.recents.isEmpty {
                        Text("Deine letzten Teleports erscheinen hier.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(session.recents) { place in
                        placeButton(place)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    session.removeRecent(place)
                                } label: {
                                    Label("Löschen", systemImage: "trash.fill")
                                }
                            }
                    }
                }
            }
            .navigationTitle("Orte")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .alert("Favorit umbenennen", isPresented: Binding(
                get: { placeToRename != nil },
                set: { if !$0 { placeToRename = nil } }
            )) {
                TextField("Name", text: $renameText)
                Button("Abbrechen", role: .cancel) {
                    placeToRename = nil
                }
                Button("Speichern") {
                    if let place = placeToRename {
                        session.renameFavorite(place, to: renameText)
                    }
                    placeToRename = nil
                }
            } message: {
                Text("Wähle einen Namen, den du später leicht wiedererkennst.")
            }
        }
    }

    private func placeButton(_ place: SavedPlace) -> some View {
        Button {
            session.teleport(to: place.coordinate, pairing: pairing)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name).foregroundStyle(.primary)
                Text(String(format: "%.5f, %.5f", place.latitude, place.longitude))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

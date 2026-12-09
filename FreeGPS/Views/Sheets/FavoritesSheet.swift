import SwiftUI

struct FavoritesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(FavoritesStore.self) private var favoritesStore
    @Environment(GPSSimulationEngine.self) private var engine

    @State private var searchText: String = ""
    @State private var editingFavorite: FavoriteLocation?
    @State private var editName: String = ""
    @State private var editSubtitle: String = ""

    private var filteredFavorites: [FavoriteLocation] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return favoritesStore.favorites }
        return favoritesStore.favorites.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed) ||
            $0.subtitle.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredFavorites.isEmpty {
                    ContentUnavailableView(
                        "Keine Favoriten",
                        systemImage: "star.slash",
                        description: Text("Speichern Sie beliebige Orte direkt über das Dashboard auf der Karte.")
                    )
                } else {
                    ForEach(filteredFavorites) { fav in
                        HStack(spacing: 12) {
                            Image(systemName: fav.iconName)
                                .font(.title3)
                                .foregroundStyle(FreeGPSTheme.turquoise)
                                .frame(width: 32)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(fav.name)
                                    .font(.headline)
                                if !fav.subtitle.isEmpty {
                                    Text(fav.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(CoordinateFormatter.formatDecimal(fav.coordinate, precision: 5))
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Menu {
                                Button {
                                    engine.mode = .singlePoint
                                    engine.teleport(
                                        to: fav.coordinate,
                                        title: fav.name,
                                        source: .favorite,
                                        focusMap: true
                                    )
                                    dismiss()
                                } label: {
                                    Label("Hierhin teleportieren", systemImage: "location.viewfinder")
                                }

                                Button {
                                    engine.mode = .route
                                    engine.addWaypoint(fav.coordinate, name: fav.name)
                                    engine.focusCamera(on: fav.coordinate)
                                    dismiss()
                                } label: {
                                    Label("Zur Route hinzufügen", systemImage: "plus.circle")
                                }

                                Button {
                                    editingFavorite = fav
                                    editName = fav.name
                                    editSubtitle = fav.subtitle
                                } label: {
                                    Label("Umbenennen", systemImage: "pencil")
                                }

                                Button(role: .destructive) {
                                    favoritesStore.delete(id: fav.id)
                                } label: {
                                    Label("Löschen", systemImage: "trash")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.title3)
                                    .foregroundStyle(FreeGPSTheme.electricBlue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            engine.mode = .singlePoint
                            engine.teleport(
                                to: fav.coordinate,
                                title: fav.name,
                                source: .favorite,
                                focusMap: true
                            )
                            dismiss()
                        }
                    }
                    .onDelete { offsets in
                        let idsToDelete = offsets.map { filteredFavorites[$0].id }
                        idsToDelete.forEach { favoritesStore.delete(id: $0) }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Favoriten durchsuchen")
            .navigationTitle("Favoriten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            let coord = engine.simulatedCoordinate ?? engine.selectedTargetCoordinate
                            favoritesStore.add(
                                name: engine.selectedTargetTitle,
                                subtitle: CoordinateFormatter.formatDecimal(coord, precision: 4),
                                coordinate: coord
                            )
                        } label: {
                            Label("Aktuellen Zielort speichern", systemImage: "star.badge.plus")
                        }

                        Button {
                            favoritesStore.restoreDefaults()
                        } label: {
                            Label("Standardorte wiederherstellen", systemImage: "arrow.counterclockwise")
                        }
                    } label: {
                        Image(systemName: "plus.circle")
                    }
                }
            }
            .alert("Favorit bearbeiten", isPresented: Binding(
                get: { editingFavorite != nil },
                set: { if !$0 { editingFavorite = nil } }
            )) {
                TextField("Name", text: $editName)
                TextField("Beschreibung", text: $editSubtitle)
                Button("Abbrechen", role: .cancel) { editingFavorite = nil }
                Button("Speichern") {
                    if let fav = editingFavorite {
                        favoritesStore.update(fav, name: editName, subtitle: editSubtitle, iconName: fav.iconName)
                    }
                    editingFavorite = nil
                }
            }
        }
    }
}

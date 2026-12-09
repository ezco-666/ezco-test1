import SwiftUI

struct HistorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(HistoryStore.self) private var historyStore
    @Environment(GPSSimulationEngine.self) private var engine

    @State private var confirmClearAll = false

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "de_DE")
        df.dateStyle = .short
        df.timeStyle = .medium
        return df
    }()

    var body: some View {
        NavigationStack {
            List {
                if historyStore.entries.isEmpty {
                    ContentUnavailableView(
                        "Noch kein Verlauf",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Sobald Sie einen virtuellen Standort setzen oder eine Route starten, erscheint er hier.")
                    )
                } else {
                    ForEach(historyStore.entries) { entry in
                        Button {
                            engine.mode = .singlePoint
                            engine.teleport(
                                to: entry.coordinate,
                                title: entry.title,
                                source: .history,
                                focusMap: true
                            )
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundStyle(FreeGPSTheme.electricBlue)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(FreeGPSTheme.textPrimary)
                                    Text(CoordinateFormatter.formatDecimal(entry.coordinate, precision: 5))
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                    HStack(spacing: 6) {
                                        Text(entry.source.rawValue)
                                            .font(.caption2.weight(.medium))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(FreeGPSTheme.turquoise.opacity(0.15), in: Capsule())
                                            .foregroundStyle(FreeGPSTheme.turquoise)
                                        Text(Self.dateFormatter.string(from: entry.timestamp))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer()
                                Image(systemName: "arrow.uturn.right.circle")
                                    .foregroundStyle(FreeGPSTheme.turquoise)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        historyStore.delete(at: offsets)
                    }
                }
            }
            .navigationTitle("Standortverlauf")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
                if !historyStore.entries.isEmpty {
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Alle löschen", role: .destructive) {
                            confirmClearAll = true
                        }
                    }
                }
            }
            .confirmationDialog("Gesamten Standortverlauf löschen?", isPresented: $confirmClearAll, titleVisibility: .visible) {
                Button("Verlauf vollständig löschen", role: .destructive) {
                    historyStore.clearAll()
                }
                Button("Abbrechen", role: .cancel) {}
            }
        }
    }
}

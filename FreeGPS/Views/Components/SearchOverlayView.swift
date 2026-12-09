import SwiftUI
import MapKit

struct TopControlsBar: View {
    @Binding var appearanceRaw: String
    @Binding var mapVisualStyle: MapVisualStyle
    @Bindable var searchService: LocationSearchService

    let onSelectSearchResult: (CLLocationCoordinate2D, String) -> Void
    let onOpenLimits: () -> Void
    let onCenterRealLocation: () -> Void

    @Environment(GPSSimulationEngine.self) private var engine
    @FocusState private var isSearchFocused: Bool

    private var currentAppearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .system
    }

    var body: some View {
        VStack(spacing: 8) {
            // Search Bar Row
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(FreeGPSTheme.turquoise)

                    TextField("Stadt, Adresse oder Ort suchen…", text: $searchService.query)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .focused($isSearchFocused)
                        .onSubmit {
                            Task {
                                if let result = await searchService.searchDirect(text: searchService.query) {
                                    onSelectSearchResult(result.0, result.1)
                                    searchService.clear()
                                    isSearchFocused = false
                                }
                            }
                        }

                    if searchService.isSearching {
                        ProgressView()
                            .controlSize(.small)
                    } else if !searchService.query.isEmpty {
                        Button {
                            searchService.clear()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .glassPanel(cornerRadius: 16)

                // Systemgrenzen / Hilfe Button
                Button(action: onOpenLimits) {
                    Image(systemName: "info.circle.fill")
                        .font(.title3)
                        .foregroundStyle(FreeGPSTheme.turquoise)
                        .frame(width: 42, height: 42)
                        .glassPanel(cornerRadius: 14)
                }
                .accessibilityLabel("Systemgrenzen und Einrichtung")
            }

            // Autocomplete Suggestions Dropdown
            if !searchService.suggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(searchService.suggestions, id: \.self) { completion in
                        Button {
                            Task {
                                if let resolved = await searchService.resolve(completion: completion) {
                                    onSelectSearchResult(resolved.0, resolved.1)
                                    searchService.clear()
                                    isSearchFocused = false
                                }
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundStyle(FreeGPSTheme.electricBlue)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(completion.title)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(FreeGPSTheme.textPrimary)
                                        .lineLimit(1)
                                    if !completion.subtitle.isEmpty {
                                        Text(completion.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(FreeGPSTheme.textSecondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                Image(systemName: "arrow.up.left")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)

                        if completion != searchService.suggestions.last {
                            Divider().padding(.leading, 40)
                        }
                    }
                }
                .glassPanel(cornerRadius: 16)
            } else if let searchErr = searchService.searchError {
                Text(searchErr)
                    .font(.caption)
                    .foregroundStyle(FreeGPSTheme.warningAmber)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassPanel(cornerRadius: 12)
            }

            // Mode & Map Quick Controls Row
            HStack(spacing: 8) {
                // Mode Picker (Einzelpunkt / Route)
                HStack(spacing: 4) {
                    ForEach(SimulationMode.allCases) { mode in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                engine.mode = mode
                            }
                        } label: {
                            Label(mode.rawValue, systemImage: mode.iconName)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background {
                                    if engine.mode == mode {
                                        Capsule().fill(FreeGPSTheme.accentGradient)
                                    }
                                }
                                .foregroundStyle(engine.mode == mode ? .white : FreeGPSTheme.textPrimary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .glassPanel(cornerRadius: 99)

                Spacer()

                // Map Style Menu
                Menu {
                    Picker("Kartenstil", selection: $mapVisualStyle) {
                        ForEach(MapVisualStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                } label: {
                    Image(systemName: "map.fill")
                        .font(.subheadline)
                        .foregroundStyle(FreeGPSTheme.electricBlue)
                        .frame(width: 36, height: 36)
                        .glassPanel(cornerRadius: 12)
                }

                // Light / Dark / System Appearance Menu
                Menu {
                    Picker("Erscheinungsbild", selection: $appearanceRaw) {
                        ForEach(AppAppearance.allCases) { item in
                            Label(item.rawValue, systemImage: item.iconName).tag(item.rawValue)
                        }
                    }
                } label: {
                    Image(systemName: currentAppearance.iconName)
                        .font(.subheadline)
                        .foregroundStyle(FreeGPSTheme.turquoise)
                        .frame(width: 36, height: 36)
                        .glassPanel(cornerRadius: 12)
                }

                // Real GPS Center Button
                Button(action: onCenterRealLocation) {
                    Image(systemName: "location.fill")
                        .font(.subheadline)
                        .foregroundStyle(FreeGPSTheme.electricBlue)
                        .frame(width: 36, height: 36)
                        .glassPanel(cornerRadius: 12)
                }
                .accessibilityLabel("Auf echten iPhone-Standort zentrieren")
            }
        }
    }
}

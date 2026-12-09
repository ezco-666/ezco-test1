import SwiftUI
import CoreLocation

struct DashboardOverlayView: View {
    @Binding var isExpanded: Bool
    @Binding var copiedFeedback: Bool

    let onCopyCoordinates: () -> Void
    let onSaveFavorite: () -> Void
    let onOpenCoordinates: () -> Void
    let onOpenFavorites: () -> Void
    let onOpenHistory: () -> Void
    let onOpenRoutePlanner: () -> Void
    let onOpenLimits: () -> Void
    let onImportGPX: () -> Void
    let onExportGPX: () -> Void
    let onResetVirtualLocation: () -> Void

    @Environment(GPSSimulationEngine.self) private var engine

    private var displayedCoordinate: CLLocationCoordinate2D {
        engine.simulatedCoordinate ?? engine.selectedTargetCoordinate
    }

    private var displayedTitle: String {
        engine.state.isVirtualActive ? engine.simulatedTitle : engine.selectedTargetTitle
    }

    var body: some View {
        @Bindable var bindableEngine = engine

        VStack(spacing: 12) {
            // Header Row: Status Badge + Collapse Toggle
            HStack(spacing: 8) {
                StatusPill(state: engine.state)

                Button(action: onOpenLimits) {
                    HStack(spacing: 4) {
                        Image(systemName: "iphone")
                        Text("Nur In-App")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(FreeGPSTheme.turquoise)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(FreeGPSTheme.turquoise.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.down.circle.fill" : "chevron.up.circle.fill")
                        .font(.title3)
                        .foregroundStyle(FreeGPSTheme.textSecondary)
                }
            }

            // Coordinate & Telemetry Display
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(engine.state.isVirtualActive ? "Virtueller Standort" : "Ausgewähltes Ziel")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(FreeGPSTheme.textSecondary)
                        Text(displayedTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(FreeGPSTheme.textPrimary)
                            .lineLimit(1)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Button(action: onCopyCoordinates) {
                            Label(copiedFeedback ? "Kopiert" : "Kopieren", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(FreeGPSTheme.electricBlue.opacity(0.16), in: Capsule())
                                .foregroundStyle(FreeGPSTheme.electricBlue)
                        }
                        .buttonStyle(.plain)

                        Button(action: onSaveFavorite) {
                            Image(systemName: "star.fill")
                                .font(.caption.weight(.bold))
                                .padding(7)
                                .background(FreeGPSTheme.turquoise.opacity(0.18), in: Circle())
                                .foregroundStyle(FreeGPSTheme.turquoise)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Als Favorit speichern")
                    }
                }

                // Coordinates Grid
                HStack(spacing: 8) {
                    CoordinateReadoutBox(
                        label: "Breitengrad",
                        value: CoordinateFormatter.formatLatitude(displayedCoordinate.latitude)
                    )
                    CoordinateReadoutBox(
                        label: "Längengrad",
                        value: CoordinateFormatter.formatLongitude(displayedCoordinate.longitude)
                    )
                }

                if isExpanded && engine.mode == .route {
                    // Speed & Route Telemetry
                    VStack(spacing: 8) {
                        HStack {
                            Label("\(Int(engine.speedKmh.rounded())) km/h", systemImage: "speedometer")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(FreeGPSTheme.turquoise)
                            Spacer()
                            Text("Wegpunkte: \(engine.waypoints.count)")
                                .font(.caption)
                                .foregroundStyle(FreeGPSTheme.textSecondary)
                            if engine.totalRouteDistanceMeters > 0 {
                                Text("• \(CoordinateFormatter.formatDistance(engine.remainingDistanceMeters))")
                                    .font(.caption)
                                    .foregroundStyle(FreeGPSTheme.textSecondary)
                            }
                        }

                        Slider(value: $bindableEngine.speedKmh, in: 1...300, step: 1)
                            .tint(FreeGPSTheme.turquoise)

                        // Quick Speed Presets
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(SpeedPreset.allCases) { preset in
                                    Button {
                                        engine.speedKmh = preset.kmh
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: preset.iconName)
                                            Text("\(preset.rawValue) (\(Int(preset.kmh)))")
                                        }
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5)
                                        .background(
                                            abs(engine.speedKmh - preset.kmh) < 0.5
                                                ? FreeGPSTheme.turquoise.opacity(0.25)
                                                : Color.secondary.opacity(0.14),
                                            in: Capsule()
                                        )
                                        .foregroundStyle(
                                            abs(engine.speedKmh - preset.kmh) < 0.5
                                                ? FreeGPSTheme.turquoise
                                                : FreeGPSTheme.textPrimary
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }

            // Primary Action Buttons: Teleport / Start / Stop / Reset
            HStack(spacing: 10) {
                if engine.mode == .singlePoint {
                    Button {
                        engine.teleport(source: .mapTap)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "location.viewfinder")
                            Text(engine.state == .teleported ? "Neu teleportieren" : "Teleportieren")
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(FreeGPSTheme.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if engine.state.isVirtualActive {
                        Button(action: onResetVirtualLocation) {
                            Label("Zurücksetzen", systemImage: "arrow.uturn.backward")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)
                                .background(FreeGPSTheme.stopGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    // Route Simulation Controls
                    Button {
                        if engine.state == .running {
                            engine.pauseRouteSimulation()
                        } else {
                            engine.startOrResumeRouteSimulation()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: engine.state == .running ? "pause.fill" : "play.fill")
                            Text(engine.state == .running ? "Pause" : (engine.state == .paused ? "Fortsetzen" : "Start"))
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(FreeGPSTheme.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if engine.state == .running || engine.state == .paused || engine.state == .teleported {
                        Button {
                            if engine.state == .running || engine.state == .paused {
                                engine.stopRouteSimulation()
                            } else {
                                onResetVirtualLocation()
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "stop.fill")
                                Text(engine.state == .teleported ? "Reset" : "Stopp")
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(FreeGPSTheme.stopGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Bottom Navigation / Tool Bar
            if isExpanded {
                Divider()
                HStack(spacing: 0) {
                    DashboardToolButton(title: "Koordinaten", icon: "number", action: onOpenCoordinates)
                    DashboardToolButton(title: "Favoriten", icon: "star.fill", action: onOpenFavorites)
                    DashboardToolButton(title: "Verlauf", icon: "clock.arrow.circlepath", action: onOpenHistory)
                    DashboardToolButton(title: "Route", icon: "point.topleft.down.to.point.bottomright.curvepath", action: onOpenRoutePlanner)
                    Menu {
                        Button {
                            onImportGPX()
                        } label: {
                            Label("GPX importieren", systemImage: "square.and.arrow.down")
                        }
                        Button {
                            onExportGPX()
                        } label: {
                            Label("GPX exportieren (Xcode/Share)", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "doc.text.fill")
                                .font(.subheadline)
                            Text("GPX")
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(FreeGPSTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding(14)
        .glassPanel(cornerRadius: 22)
    }
}

private struct StatusPill: View {
    let state: SimulationState

    private var dotColor: Color {
        switch state {
        case .idle: return .secondary
        case .teleported: return FreeGPSTheme.electricBlue
        case .running: return FreeGPSTheme.activeEmerald
        case .paused: return FreeGPSTheme.warningAmber
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)
            Text(state.badgeTitle)
                .font(.caption.weight(.bold))
                .foregroundStyle(FreeGPSTheme.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(dotColor.opacity(0.14), in: Capsule())
    }
}

private struct CoordinateReadoutBox: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(FreeGPSTheme.textSecondary)
            Text(value)
                .font(.system(.caption, design: .monospaced).weight(.semibold))
                .foregroundStyle(FreeGPSTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct DashboardToolButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.subheadline)
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundStyle(FreeGPSTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

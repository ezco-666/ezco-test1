import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "System"
    case dark = "Dunkel"
    case light = "Hell"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .dark: return "moon.stars.fill"
        case .light: return "sun.max.fill"
        }
    }
}

@main
struct FreeGPSApp: App {
    @AppStorage("freegps.appearance") private var appearanceRaw: String = AppAppearance.system.rawValue
    @State private var simulationEngine = GPSSimulationEngine()
    @State private var favoritesStore = FavoritesStore()
    @State private var historyStore = HistoryStore()
    @State private var deviceLocationService = DeviceLocationService()

    private var currentAppearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            ContentView(appearanceRaw: $appearanceRaw)
                .environment(simulationEngine)
                .environment(favoritesStore)
                .environment(historyStore)
                .environment(deviceLocationService)
                .preferredColorScheme(currentAppearance.colorScheme)
                .tint(FreeGPSTheme.turquoise)
                .onAppear {
                    simulationEngine.onLocationCommitted = { coordinate, title, source in
                        historyStore.record(coordinate: coordinate, title: title, source: source)
                    }
                }
                .onOpenURL { url in
                    simulationEngine.importGPX(from: url)
                }
        }
    }
}

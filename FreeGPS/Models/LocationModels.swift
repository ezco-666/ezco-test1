import Foundation
import CoreLocation
import MapKit
import SwiftUI

enum SimulationMode: String, CaseIterable, Identifiable {
    case singlePoint = "Einzelpunkt"
    case route = "Route"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .singlePoint: return "mappin.and.ellipse"
        case .route: return "point.topleft.down.to.point.bottomright.curvepath"
        }
    }
}

enum SimulationState: Equatable {
    case idle
    case teleported
    case running
    case paused

    var badgeTitle: String {
        switch self {
        case .idle: return "Bereit (Kein Ziel)"
        case .teleported: return "In-App aktiv (Teleport)"
        case .running: return "In-App aktiv (Route)"
        case .paused: return "In-App pausiert"
        }
    }

    var isVirtualActive: Bool {
        self != .idle
    }
}

enum RouteLoopMode: String, CaseIterable, Identifiable {
    case once = "Einmalig"
    case loop = "Endlosschleife"
    case pingPong = "Hin & Zurück"

    var id: String { rawValue }
}

enum MapVisualStyle: String, CaseIterable, Identifiable {
    case standard = "Karte"
    case hybrid = "Hybrid"
    case imagery = "Satellit"

    var id: String { rawValue }

    var mapStyle: MapStyle {
        switch self {
        case .standard:
            return .standard(elevation: .realistic, pointsOfInterest: .including([.publicTransport, .airport, .park, .museum]))
        case .hybrid:
            return .hybrid(elevation: .realistic)
        case .imagery:
            return .imagery(elevation: .realistic)
        }
    }
}

enum SpeedPreset: String, CaseIterable, Identifiable {
    case walk = "Gehen"
    case jog = "Joggen"
    case bike = "Fahrrad"
    case car = "Auto"
    case highway = "Autobahn"
    case plane = "Flugzeug"

    var id: String { rawValue }

    var kmh: Double {
        switch self {
        case .walk: return 5
        case .jog: return 10
        case .bike: return 20
        case .car: return 50
        case .highway: return 110
        case .plane: return 800
        }
    }

    var iconName: String {
        switch self {
        case .walk: return "figure.walk"
        case .jog: return "figure.run"
        case .bike: return "bicycle"
        case .car: return "car.fill"
        case .highway: return "road.lanes"
        case .plane: return "airplane"
        }
    }
}

enum LocationSource: String, Codable {
    case mapTap = "Kartenauswahl"
    case search = "Suche"
    case manual = "Manuelle Eingabe"
    case favorite = "Favorit"
    case history = "Verlauf"
    case gpx = "GPX-Import"
    case route = "Routen-Simulation"
}

struct RouteWaypoint: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var altitude: Double

    init(
        id: UUID = UUID(),
        name: String,
        coordinate: CLLocationCoordinate2D,
        altitude: Double = 35.0
    ) {
        self.id = id
        self.name = name
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.altitude = altitude
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct FavoriteLocation: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var subtitle: String
    var latitude: Double
    var longitude: Double
    var iconName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        subtitle: String = "",
        coordinate: CLLocationCoordinate2D,
        iconName: String = "star.fill",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.iconName = iconName
        self.createdAt = createdAt
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct LocationHistoryEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var latitude: Double
    var longitude: Double
    var source: LocationSource
    var timestamp: Date

    init(
        id: UUID = UUID(),
        title: String,
        coordinate: CLLocationCoordinate2D,
        source: LocationSource,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.source = source
        self.timestamp = timestamp
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct BundledGPXSample: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let fileName: String
}

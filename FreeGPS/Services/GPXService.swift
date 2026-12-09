import Foundation
import CoreLocation
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static var gpx: UTType {
        UTType(filenameExtension: "gpx") ?? .xml
    }
}

struct GPXFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.gpx, .xml] }
    static var writableContentTypes: [UTType] { [.gpx] }

    var xmlContent: String

    init(xmlContent: String) {
        self.xmlContent = xmlContent
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let string = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.xmlContent = string
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = Data(xmlContent.utf8)
        return FileWrapper(regularFileWithContents: data)
    }
}

enum GPXError: LocalizedError {
    case unreadableFile
    case noCoordinatesFound
    case invalidXML(String)

    var errorDescription: String? {
        switch self {
        case .unreadableFile:
            return "Die GPX-Datei konnte nicht gelesen werden."
        case .noCoordinatesFound:
            return "In der GPX-Datei wurden keine gültigen Wegpunkte oder Trackpunkte gefunden."
        case .invalidXML(let reason):
            return "Ungültiges GPX-Format: \(reason)"
        }
    }
}

final class GPXParser: NSObject, XMLParserDelegate {
    private var waypoints: [RouteWaypoint] = []
    private var trackPoints: [RouteWaypoint] = []
    private var routePoints: [RouteWaypoint] = []

    private var currentElement = ""
    private var currentLat: Double?
    private var currentLon: Double?
    private var currentEle: Double = 35.0
    private var currentName = ""
    private var insidePointTag: String?
    private var textBuffer = ""

    static func parse(url: URL) throws -> [RouteWaypoint] {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }
        guard let data = try? Data(contentsOf: url) else {
            throw GPXError.unreadableFile
        }
        return try parse(data: data)
    }

    static func parse(data: Data) throws -> [RouteWaypoint] {
        let parserDelegate = GPXParser()
        let xmlParser = XMLParser(data: data)
        xmlParser.delegate = parserDelegate

        guard xmlParser.parse() else {
            let reason = xmlParser.parserError?.localizedDescription ?? "Unbekannter Parser-Fehler"
            throw GPXError.invalidXML(reason)
        }

        let result: [RouteWaypoint]
        if !parserDelegate.trackPoints.isEmpty {
            result = parserDelegate.trackPoints
        } else if !parserDelegate.routePoints.isEmpty {
            result = parserDelegate.routePoints
        } else {
            result = parserDelegate.waypoints
        }

        guard !result.isEmpty else {
            throw GPXError.noCoordinatesFound
        }
        return result
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        currentElement = elementName.lowercased()
        textBuffer = ""

        if ["trkpt", "rtept", "wpt"].contains(currentElement) {
            insidePointTag = currentElement
            currentLat = attributeDict["lat"].flatMap(Double.init)
            currentLon = attributeDict["lon"].flatMap(Double.init)
            currentEle = 35.0
            currentName = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        textBuffer += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let closing = elementName.lowercased()
        let trimmed = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines)

        if insidePointTag != nil {
            if closing == "ele", let elevation = Double(trimmed) {
                currentEle = elevation
            } else if closing == "name", !trimmed.isEmpty {
                currentName = trimmed
            } else if closing == insidePointTag {
                if let lat = currentLat,
                   let lon = currentLon,
                   (-90.0...90.0).contains(lat),
                   (-180.0...180.0).contains(lon) {
                    let index: Int
                    switch closing {
                    case "trkpt": index = trackPoints.count + 1
                    case "rtept": index = routePoints.count + 1
                    default: index = waypoints.count + 1
                    }
                    let label = currentName.isEmpty ? "Punkt \(index)" : currentName
                    let point = RouteWaypoint(
                        name: label,
                        coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                        altitude: currentEle
                    )
                    switch closing {
                    case "trkpt": trackPoints.append(point)
                    case "rtept": routePoints.append(point)
                    default: waypoints.append(point)
                    }
                }
                insidePointTag = nil
                currentLat = nil
                currentLon = nil
            }
        }
        textBuffer = ""
    }
}

enum GPXExporter {
    static func generateGPX(
        name: String,
        waypoints: [RouteWaypoint],
        singleCoordinate: CLLocationCoordinate2D? = nil
    ) -> String {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime]
        let now = Date()

        var lines: [String] = [
            "<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
            "<gpx version=\"1.1\" creator=\"FreeGPS iOS\" xmlns=\"http://www.topografix.com/GPX/1/1\">",
            "  <metadata>",
            "    <name>\(escapeXML(name))</name>",
            "    <time>\(isoFormatter.string(from: now))</time>",
            "  </metadata>"
        ]

        let pointsToExport: [RouteWaypoint]
        if !waypoints.isEmpty {
            pointsToExport = waypoints
        } else if let coord = singleCoordinate {
            pointsToExport = [RouteWaypoint(name: name, coordinate: coord)]
        } else {
            pointsToExport = []
        }

        if pointsToExport.count == 1, let single = pointsToExport.first {
            lines.append(
                String(
                    format: "  <wpt lat=\"%.6f\" lon=\"%.6f\">",
                    single.latitude,
                    single.longitude
                )
            )
            lines.append("    <ele>\(String(format: "%.1f", single.altitude))</ele>")
            lines.append("    <name>\(escapeXML(single.name))</name>")
            lines.append("  </wpt>")
        } else if pointsToExport.count > 1 {
            lines.append("  <trk>")
            lines.append("    <name>\(escapeXML(name))</name>")
            lines.append("    <trkseg>")
            for (index, point) in pointsToExport.enumerated() {
                let pointTime = now.addingTimeInterval(TimeInterval(index * 5))
                lines.append(
                    String(
                        format: "      <trkpt lat=\"%.6f\" lon=\"%.6f\">",
                        point.latitude,
                        point.longitude
                    )
                )
                lines.append("        <ele>\(String(format: "%.1f", point.altitude))</ele>")
                lines.append("        <time>\(isoFormatter.string(from: pointTime))</time>")
                if !point.name.isEmpty {
                    lines.append("        <name>\(escapeXML(point.name))</name>")
                }
                lines.append("      </trkpt>")
            }
            lines.append("    </trkseg>")
            lines.append("  </trk>")
        }

        lines.append("</gpx>")
        return lines.joined(separator: "\n")
    }

    private static func escapeXML(_ input: String) -> String {
        input
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

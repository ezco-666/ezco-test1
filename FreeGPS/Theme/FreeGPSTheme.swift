import SwiftUI
import CoreLocation

enum FreeGPSTheme {
    // Adaptive Surfaces (Light & Dark Mode)
    static let background = Color(uiColor: .systemBackground)
    static let secondaryBackground = Color(uiColor: .secondarySystemBackground)
    static let cardSurface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.11, blue: 0.17, alpha: 0.90)
            : UIColor(red: 0.97, green: 0.98, blue: 1.00, alpha: 0.92)
    })

    // Blue & Turquoise Accents
    static let electricBlue = Color(red: 0.05, green: 0.48, blue: 0.98)
    static let turquoise = Color(red: 0.00, green: 0.76, blue: 0.75)
    static let cyanGlow = Color(red: 0.08, green: 0.85, blue: 0.90)
    static let warningAmber = Color(red: 0.95, green: 0.62, blue: 0.12)
    static let stopCoral = Color(red: 0.94, green: 0.27, blue: 0.36)
    static let activeEmerald = Color(red: 0.08, green: 0.76, blue: 0.54)

    // Adaptive Text
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary

    static let accentGradient = LinearGradient(
        colors: [electricBlue, turquoise],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let stopGradient = LinearGradient(
        colors: [Color(red: 0.88, green: 0.20, blue: 0.32), Color(red: 0.96, green: 0.38, blue: 0.28)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func cardBorder(for colorScheme: ColorScheme) -> LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [
                    turquoise.opacity(0.45),
                    electricBlue.opacity(0.22),
                    Color.white.opacity(0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    electricBlue.opacity(0.26),
                    turquoise.opacity(0.22),
                    Color.black.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct GlassPanelModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.regularMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(FreeGPSTheme.cardSurface.opacity(colorScheme == .dark ? 0.58 : 0.72))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(FreeGPSTheme.cardBorder(for: colorScheme), lineWidth: 1)
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.42 : 0.14),
                radius: colorScheme == .dark ? 18 : 12,
                x: 0,
                y: 8
            )
    }
}

extension View {
    func glassPanel(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassPanelModifier(cornerRadius: cornerRadius))
    }
}

enum CoordinateFormatter {
    static func formatDecimal(_ coordinate: CLLocationCoordinate2D, precision: Int = 6) -> String {
        String(format: "%.\(precision)f, %.\(precision)f", coordinate.latitude, coordinate.longitude)
    }

    static func formatLatitude(_ lat: Double) -> String {
        let hemisphere = lat >= 0 ? "N" : "S"
        return String(format: "%.6f° %@", abs(lat), hemisphere)
    }

    static func formatLongitude(_ lon: Double) -> String {
        let hemisphere = lon >= 0 ? "O" : "W"
        return String(format: "%.6f° %@", abs(lon), hemisphere)
    }

    static func formatDistance(_ meters: Double) -> String {
        if meters < 1000 {
            return String(format: "%.0f m", meters)
        }
        return String(format: "%.2f km", meters / 1000.0)
    }

    static func formatDuration(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "–" }
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d Std %02d Min", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%d:%02d Min", minutes, secs)
        } else {
            return "\(secs) Sek"
        }
    }
}

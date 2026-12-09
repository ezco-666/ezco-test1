# FreeGPS für iOS

**FreeGPS** ist eine kostenlose, eigenständige SwiftUI-App für das iPhone (iOS 17+), inspiriert von modernen Location-Tools wie GeoPort. Sie bietet eine vollständige In-App-GPS-Simulation mit interaktiver Weltkarte, Ortssuche, manueller Koordinateneingabe, Favoritenverwaltung, Standortverlauf, Routen-Simulation und GPX-Import/-Export — **ohne Abonnement, ohne Werbung und ausschließlich mit öffentlichen Apple-APIs** (`SwiftUI`, `MapKit`, `CoreLocation`, `Observation`, `UniformTypeIdentifiers`).

---

## Technische Realität: Was auf einem normalen iPhone tatsächlich funktioniert

Eine reguläre iOS-App läuft innerhalb der Apple-App-Sandbox und kann den systemweiten GPS-Standort anderer Apps nicht eigenmächtig überschreiben. Deshalb unterscheidet **FreeGPS** ausdrücklich zwischen drei Ebenen:

| Ebene | Funktionsumfang | Voraussetzungen |
| :--- | :--- | :--- |
| **1. Standortsimulation innerhalb von FreeGPS** | Interaktive Weltkarte, Zielauswahl per Tipp, Städte-/Adresssuche (`MKLocalSearch`), manuelle Koordinaten, Teleport, Zurücksetzen, Routen-Simulation mit Straßenführung (`MKDirections`), Geschwindigkeit (1–300+ km/h), GPX-Import/-Export, Favoriten, Standortverlauf, Koordinaten kopieren, Heller & Dunkler Modus. | **Nur das iPhone** — kein PC, kein Mac, kein Jailbreak, keine USB-Verbindung im Betrieb. |
| **2. Systemweite Standortänderung für andere Apps (Entwickler-Workflow)** | Simuliert den GPS-Standort für andere Apps auf demselben Testgerät über Apples offizielle Entwickler-Schnittstelle (Developer Disk Image / Xcode GPX Location Simulation / Desktop-Tools wie GeoPort). | **Mac/PC erforderlich** (USB- oder WLAN-Entwicklerverbindung + iOS-Entwicklermodus). FreeGPS liefert hierfür einen **1-Klick-GPX-Export** und eine fertige Xcode-GPX-Konfiguration (`FreeGPS.xcscheme`). |
| **3. Systemweites Spoofing direkt am iPhone ohne PC** | Dauerhaftes Überschreiben von `locationd` für Drittanbieter-Apps direkt vom Gerät aus. | **Nur mit Jailbreak / besonderen Systemrechten** möglich — mit öffentlichen Apple-APIs nicht umsetzbar und in FreeGPS bewusst nicht vorgetäuscht. |

---

## Projektstruktur

```text
FreeGPS.xcodeproj/
  ├── project.pbxproj
  └── xcshareddata/xcschemes/FreeGPS.xcscheme
FreeGPS/
  ├── App/
  │   ├── FreeGPSApp.swift
  │   └── Info.plist
  ├── Models/
  │   └── LocationModels.swift
  ├── Services/
  │   ├── DeviceLocationService.swift
  │   ├── FavoritesStore.swift
  │   ├── GPSSimulationEngine.swift
  │   ├── GPXService.swift
  │   ├── HistoryStore.swift
  │   └── LocationSearchService.swift
  ├── Theme/
  │   └── FreeGPSTheme.swift
  ├── Views/
  │   ├── ContentView.swift
  │   ├── Components/
  │   │   ├── DashboardOverlayView.swift
  │   │   └── SearchOverlayView.swift
  │   └── Sheets/
  │       ├── CoordinateInputSheet.swift
  │       ├── FavoritesSheet.swift
  │       ├── HistorySheet.swift
  │       ├── RoutePlannerSheet.swift
  │       └── SystemLimitsSheet.swift
  └── Resources/
      ├── Assets.xcassets/
      └── GPX/
          ├── Berlin_Mitte.gpx
          ├── Muenchen_Englischer_Garten.gpx
          └── Hamburg_Hafen.gpx
docs/
  └── SIDELOADLY_ANLEITUNG.md
```

---

## Kompilieren & Signierbare IPA-Datei erstellen (macOS / Xcode)

Da iOS-Apps zwingend das iOS-SDK und Xcode auf macOS zum Kompilieren benötigen, erfolgt der Build unter macOS (oder in einer macOS-CI-Umgebung):

### Option A: Direkt in Xcode auf dem iPhone testen
1. Öffnen Sie `FreeGPS.xcodeproj` in Xcode 15 oder neuer.
2. Wählen Sie unter **Signing & Capabilities** Ihr Team (auch ein kostenloser persönlicher Apple-Account funktioniert).
3. Wählen Sie Ihr angeschlossenes iPhone als Zielgerät und drücken Sie **Run (⌘R)**.
4. Für Xcode-GPX-Simulation während des Debuggings ist bereits `Berlin_Mitte.gpx` im Scheme vorkonfiguriert (`Debug → Simulate Location`).

### Option B: Signierbare `.ipa`-Datei ohne bezahltes Developer-Konto bauen
```bash
xcodebuild \
  -project FreeGPS.xcodeproj \
  -scheme FreeGPS \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  build

mkdir -p build/Payload
cp -R build/Build/Products/Release-iphoneos/FreeGPS.app build/Payload/
cd build && zip -r ../FreeGPS-unsigned.ipa Payload
```

Die erzeugte Datei `FreeGPS-unsigned.ipa` kann anschließend mit **Sideloadly** (siehe [SIDELOADLY_ANLEITUNG.md](docs/SIDELOADLY_ANLEITUNG.md)) signiert und auf dem iPhone installiert werden.

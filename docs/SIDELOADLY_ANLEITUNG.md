# Installationsanleitung für FreeGPS mit Sideloadly

Mit **Sideloadly** können Sie die unsignierte oder selbst kompilierte `FreeGPS.ipa` mithilfe Ihrer regulären, kostenlosen Apple-ID auf Ihrem iPhone installieren — **ohne bezahltes Apple-Developer-Konto (99 €/Jahr)** und **ohne Jailbreak**.

> [!NOTE]
> Für die einmalige Übertragung und Signierung auf das iPhone wird Sideloadly auf einem Computer (Windows oder macOS) benötigt. Danach läuft **FreeGPS** eigenständig direkt auf dem iPhone ohne PC- oder USB-Verbindung.

---

## 1. Voraussetzungen

1. **iPhone mit iOS 17.0 oder neuer**
2. **Signierbare `FreeGPS.ipa`** (erzeugt auf einem Mac über `xcodebuild` / GitHub Actions macOS-Runner gemäß `README.md`)
3. **Sideloadly** (kostenlos herunterladbar auf der offiziellen Sideloadly-Website für Windows oder macOS)
4. **Unter Windows:** iTunes und iCloud direkt von Apple (nicht aus dem Microsoft Store) installiert, damit die Apple-USB-Treiber vorhanden sind.
5. **USB-Kabel** zur einmaligen Installation.

---

## 2. Installation Schritt für Schritt

1. **iPhone verbinden:** Verbinden Sie Ihr iPhone per USB-Kabel mit dem Computer und bestätigen Sie am iPhone ggf. **„Diesem Computer vertrauen“**.
2. **Sideloadly starten:** Öffnen Sie Sideloadly. Ihr iPhone sollte im Feld **iDevice** automatisch angezeigt werden.
3. **IPA-Datei laden:** Ziehen Sie `FreeGPS.ipa` per Drag & Drop auf das IPA-Symbol in Sideloadly (oder klicken Sie auf das IPA-Symbol und wählen die Datei aus).
4. **Apple-ID eingeben:** Tragen Sie im Feld **Apple ID** Ihre Apple-E-Mail-Adresse ein.
   - *Hinweis:* Bei erstmaliger Nutzung fragt Sideloadly nach Ihrem Apple-ID-Passwort und dem 6-stelligen Zwei-Faktor-Authentifizierungscode.
5. **Installation starten:** Klicken Sie auf **Start**. Sideloadly signiert `FreeGPS` mit Ihrem persönlichen Entwicklungszertifikat und installiert die App auf Ihrem iPhone.

---

## 3. App auf dem iPhone vertrauen & Entwicklermodus aktivieren

Nach der Installation startet iOS selbst signierte Apps erst nach zwei einmaligen Freigaben:

### A) Entwickler-Zertifikat vertrauen
1. Öffnen Sie auf dem iPhone **Einstellungen → Allgemein → VPN & Geräteverwaltung**.
2. Tippen Sie unter *Entwickler-App* auf Ihre Apple-ID.
3. Tippen Sie auf **„[Ihre Apple-ID] vertrauen“** und bestätigen Sie.

### B) Entwicklermodus aktivieren (iOS 16+)
1. Öffnen Sie **Einstellungen → Datenschutz & Sicherheit**.
2. Scrollen Sie ganz nach unten zu **Entwicklermodus**.
3. Aktivieren Sie den Schalter, starten Sie das iPhone neu und bestätigen Sie nach dem Neustart die Aktivierung.

---

## 4. Nutzung & 7-Tage-Hinweis bei kostenlosen Apple-IDs

- **Betrieb:** Nach der Installation läuft FreeGPS komplett eigenständig auf dem iPhone — ohne PC, ohne USB-Kabel und ohne Internetzwang für gespeicherte Favoriten/GPX-Routen.
- **Laufzeit bei kostenloser Apple-ID:** Apple beschränkt kostenlos signierte Sideload-Apps auf **7 Tage**. Danach muss die App über Sideloadly (auch per WLAN-Refresh möglich) erneut signiert werden; Ihre gespeicherten Favoriten und Ihr Standortverlauf bleiben erhalten, solange Sie die App zuvor nicht löschen.
- **Systemgrenzen beachten:** Alle Karten-, Such-, Favoriten-, Verlaufs-, Teleport- und Routenfunktionen arbeiten innerhalb von FreeGPS. Für systemweite GPX-Simulation anderer Apps ist gemäß iOS-Architektur ein Mac/PC-Entwicklerwerkzeug (z. B. Xcode GPX oder GeoPort) erforderlich.

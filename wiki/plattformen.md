# Plattformen: Windows, macOS, Linux

Ziel: ein Programm für drei Systeme. Der Build läuft auf GitHub, du brauchst dafür keinen Rechner. Getestet wird auf deinen Geräten.

## Überblick

```mermaid
flowchart LR
    Code[Quellcode auf GitHub] --> CI{GitHub Actions}
    CI --> W[Windows: .exe]
    CI --> M[macOS: Universal .dmg]
    CI --> L[Linux: AppImage]
    W --> T1[Test: Windows-PC]
    M --> T2[Test: MacBook Air M1 und Intel-Mac]
    L --> T3[Test: CachyOS]
    T1 --> R[Release vX.Y.Z]
    T2 --> R
    T3 --> R
```

## Entscheidungen

| Thema | Entscheidung | Warum |
|---|---|---|
| Windows | `.exe` mit Icon, fertig | bereits umgesetzt |
| macOS Architektur | Universal-Binary (Intel und Apple Silicon in einer Datei) | ein Download für alle Macs |
| macOS Signierung | offen (siehe unten) | Kosten gegen Warnung beim Öffnen |
| Linux Format | AppImage | CachyOS ist Arch-basiert, `.deb` passt nicht; AppImage läuft auf den meisten Distributionen |
| Linux Architektur | x86_64 | ARM-Linux ist nicht geplant |

## Ablauf

```mermaid
flowchart TD
    A[1. Code anpassen] --> B[2. CI-Matrix: Windows, macOS, Linux]
    B --> C[3. Paketieren]
    C --> D[4. Testen auf den Geräten]
    D -->|Fehler| A
    D -->|ok| E[5. Tag setzen, Release]
```

### 1. Code anpassen
- `src/app.rs`: „Zielordner öffnen“ bekommt einen macOS-Zweig mit `open`. Linux bleibt bei `xdg-open`.
- Icon für macOS: `.icns` aus `assets/icon.png` mit `iconutil` erzeugen (Ordner `icon.iconset` mit mehreren Größen).
- Icon für Linux: `icon.png` und eine `.desktop`-Datei für das Startmenü.
- Einstellungen bleiben unter `~/.config/audio-konverter`. Das funktioniert auf macOS und Linux.

### 2. CI-Matrix
Aus `windows.yml` wird ein Workflow mit drei Jobs:

| Job | Runner | Was passiert |
|---|---|---|
| Windows | `windows-latest` | wie bisher, `.exe` |
| macOS | Apple-Silicon-Runner und Intel-Runner | je ein Binary, dann mit `lipo` zusammengeführt, als `.dmg` verpackt |
| Linux | `ubuntu-22.04` | GTK3 und X11/Wayland-Pakete per `apt`, AppImage bauen |

Warum Ubuntu 22.04 für Linux: Das AppImage läuft auf Systemen mit gleicher oder neuerer Systembibliothek. Auf einem älteren Runner gebaut, läuft es auf mehr Distributionen.

Falls der Intel-Runner nicht mehr verfügbar ist, baut der Apple-Silicon-Runner das Intel-Binary per Cross-Kompilierung.

### 3. Paketieren
- **macOS:** `.app`-Bundle erstellen, Universal-Binary mit `lipo -create`, `.dmg` mit `hdiutil`.
- **Linux:** AppImage mit `linuxdeploy` und `appimagetool`.
- Beide Artefakte werden als Actions-Artefakt hochgeladen, bei einem Tag zusätzlich ins Release.

### 4. Testen
| Prüfung | Windows | MacBook Air M1 | Intel-Mac | CachyOS |
|---|---|---|---|---|
| Starten | | | | |
| Ordner hinzufügen (Dialog) | | | | |
| Umwandeln MP3, AIFF, FLAC | | | | |
| Einstellungen bleiben nach Neustart | | | | |
| „Zielordner öffnen“ | | | | |
| Icon in Fenster und Startleiste | | | | |
| Pfade mit Leerzeichen und Umlauten | | | | |
| Wayland und X11 | – | – | – | |

Auf CachyOS zusätzlich: einmal unter Wayland, einmal unter X11 starten, weil `rfd` den Dialog dort unterschiedlich öffnet.

### 5. Release
Tag `vX.Y.Z` setzen. Die Versionsprüfung aus `scripts/check-release-version.py` prüft vorher, dass Tag und `Cargo.toml` übereinstimmen.

## Signierung macOS

| Option | Kosten | Nutzer sehen |
|---|---|---|
| A: ohne Signierung | kostenlos | Warnung „Entwickler nicht verifiziert“, Öffnen per Rechtsklick. Hinweis in der README |
| B: Apple Developer Program | 99 USD pro Jahr | keine Warnung, nach Notarisierung |

Entscheidung offen. Für Freunde reicht Option A mit Hinweis.

## Risiken
- `rfd` braucht auf CachyOS GTK3 oder das XDG-Portal. Fehlt es, öffnet sich der Ordnerdialog nicht. Das wird beim Test sichtbar.
- Das AppImage ist nur für x86_64 gebaut.
- Macs mit Intel-Chip sind schwer zu testen, wenn nur ein Apple-Silicon-Mac da ist. Die Universal-Datei ist dann nicht auf dem Intel-Teil geprüft. Ein Intel-Mac solltest du dafür nutzen, oder jemand mit einem Intel-Mac testet.

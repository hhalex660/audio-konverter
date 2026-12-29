# Plattformen: Windows, Linux, macOS

Ziel: ein Programm für drei Systeme. Gebaut wird auf GitHub, du brauchst dafür keinen eigenen Rechner. Getestet wird auf deinen Geräten.

Stand: Windows fertig. Linux gebaut (`linux.yml`), Unter CachyOS (Wayland) weitgehend getestet, X11 über XWayland geprüft. macOS kommt später.

## Überblick

```mermaid
flowchart LR
    Code[Quellcode auf GitHub] --> W1[windows.yml]
    Code --> L1[linux.yml]
    Code -.später.-> M1[macOS-Workflow]
    W1 --> W[Windows: .exe]
    L1 --> L[Linux: .tar.gz]
    M1 -.-> M[macOS: Universal .dmg]
    W --> T1[Test: Windows-PC]
    L --> T3[Test: CachyOS, KDE Plasma]
    M -.-> T2[Test: MacBook Air M1 und Intel-Mac]
    T1 --> R[Release vX.Y.Z]
    T3 -.nach bestandenem Test.-> R
```

## Entscheidungen

| Thema | Entscheidung | Warum |
|---|---|---|
| Windows | `.exe` mit Icon | fertig |
| Linux-Format | `.tar.gz` mit Programm, Icon, `.desktop`-Datei und `installieren.sh` | KISS: kein AppImage (bräuchte `fuse2` auf CachyOS und mehr Werkzeuge in der CI), kein `.deb` (CachyOS ist Arch-basiert) |
| Linux-Workflow | eigene Datei `linux.yml` | `windows.yml` bleibt unverändert, der Windows-Build kann nicht kaputtgehen |
| Linux-Download | erst nur als Actions-Artefakt, kein Release | `windows.yml` legt das Release mit `gh release create` an; ein zweiter Workflow würde beim selben Tag scheitern. Zusammenführen nach bestandenem Test |
| Linux-Runner | `ubuntu-22.04` | Eine dort gebaute Datei läuft auch auf neueren Systemen (glibc), CachyOS ist neuer |
| Icon unter Wayland | `with_app_id("audio-konverter")` in `main.rs` | KDE nimmt das Icon unter Wayland aus der `.desktop`-Datei. Windows und macOS ignorieren die Zeile (geprüft im Quellcode von egui-winit 0.29.1) |
| macOS | Universal-Binary (Intel und Apple Silicon), `.dmg` | später |
| macOS-Signierung | offen | später |

## Linux: Ablauf

```mermaid
flowchart TD
    A[Push vom Windows-PC aus VS Code] --> B[GitHub: Actions → Linux-Build → Run workflow]
    B --> C[cargo test und cargo build auf Ubuntu 22.04]
    C --> D[Paket packen: audio-konverter-linux.tar.gz]
    D --> E[Download: Artefakt audio-konverter-linux]
    E --> F[CachyOS starten, entpacken]
    F --> G[Starten: ./audio-konverter]
    G --> H{läuft?}
    H -->|ja| I[sh installieren.sh → Startmenü und Icon]
    I --> J[Testtabelle ausfüllen, Ergebnis melden]
    H -->|nein| K[Fehlermeldung wörtlich melden]
    K --> A
```

### 1. Bauen (am Windows-PC)
1. Änderungen pushen.
2. Auf GitHub: *Actions → Linux-Build → Run workflow*.
3. Wenn der Lauf grün ist: unten bei *Artifacts* `audio-konverter-linux` herunterladen. GitHub liefert eine `.zip`, darin liegt `audio-konverter-linux.tar.gz`. Das `.tar.gz` behält die Ausführungsrechte, darum ist es extra verpackt.
4. Auf CachyOS die Datei direkt von GitHub laden (im Browser angemeldet) oder per USB-Stick übertragen.

### 2. Testen (auf CachyOS)
```sh
tar -xzf audio-konverter-linux.tar.gz
cd audio-konverter
./audio-konverter
```
Wenn das Programm läuft, für Startmenü und Icon einmal installieren (ohne root, nur für deinen Benutzer):
```sh
sh installieren.sh
```
Das legt ab: `~/.local/bin/audio-konverter`, `~/.local/share/applications/audio-konverter.desktop`, `~/.local/share/icons/hicolor/256x256/apps/audio-konverter.png`.

Entfernen:
```sh
rm ~/.local/bin/audio-konverter ~/.local/share/applications/audio-konverter.desktop ~/.local/share/icons/hicolor/256x256/apps/audio-konverter.png
```

Rust brauchst du auf CachyOS nur, falls die Datei von GitHub nicht läuft und wir den Fehler dort suchen müssen.

### 3. Prüfen

| Prüfung | Windows | CachyOS Wayland | CachyOS X11 | MacBook Air M1 | Intel-Mac |
|---|---|---|---|---|---|
| Starten | ✓ | ✓ | ✓ (XWayland) | später | später |
| Ordner hinzufügen (Dialog) | ✓ | ✓ | ✓ (XWayland) | | |
| Drag & Drop eines Ordners | ✗ | ✗ | | | |
| Umwandeln nach AIFF, MP3, FLAC | ✓ | ✓ (58 Tracks, 27 s) | ✓ (XWayland) | | |
| Cover eingebettet | ✓ | ✓ (WAV, FLAC, MP3) | | | |
| Einstellungen bleiben nach Neustart (Linux: `~/.config/audio-konverter`) | ✓ | ✓ | | | |
| „Zielordner öffnen“ (Linux: `xdg-open`, öffnet Dolphin) | ✓ | ✓ | | | |
| Protokoll (CSV) | | ✓ | | | |
| Icon in Fenster und Taskleiste (Linux: nach `installieren.sh`) | ✓ | ✓ | | | |
| Pfade mit Leerzeichen und Umlauten | | ✓ | | | |
| Versteckte Ordner (`.name`) werden übersprungen | | ✓ | | | |

Plasma ab 6.8 hat keine X11-Sitzung mehr. Die X11-Spalte ist deshalb mit XWayland geprüft: `env -u WAYLAND_DISPLAY ./target/release/audio-konverter`.

### 4. Release (nach bestandenem Test)
Erst dann wird Linux an das Release gehängt. Dafür bekommt `linux.yml` bei Tags `gh release upload` und wartet auf den Windows-Job, oder beide Workflows werden zu einem zusammengelegt. Das entscheiden wir nach dem Test.

## macOS (später)

```mermaid
flowchart TD
    A[open für „Zielordner öffnen“ in app.rs] --> B[Icon als .icns]
    B --> C[CI: Apple Silicon und Intel, mit lipo zu einer Datei]
    C --> D[.app in .dmg]
    D --> E[Test: MacBook Air M1 und Intel-Mac]
```

| Option Signierung | Kosten | Nutzer sehen |
|---|---|---|
| A: ohne | kostenlos | Warnung „Entwickler nicht verifiziert“, Öffnen per Rechtsklick |
| B: Apple Developer Program | 99 USD pro Jahr | keine Warnung, nach Notarisierung |

## Risiken Linux
- Der Ordnerdialog nutzt das XDG-Portal (`xdg-desktop-portal-kde`). Fehlt es, öffnet sich kein Dialog. Abhilfe: `sudo pacman -S xdg-desktop-portal-kde`.
- Grafik, Wayland und X11 werden erst beim Start geladen. Im Test-Build hängt die Datei fest nur an `libc`, `libm` und `libgcc_s`. Auf KDE Plasma ist alles andere vorhanden.
- Nur x86_64. ARM-Linux ist nicht geplant.
- `Icon=` braucht den vollen Pfad: Unter dem reinen Namen `audio-konverter` nimmt KDE ein allgemeines Audio-Symbol. `installieren.sh` setzt den Pfad.
- Falls der GitHub-Build an fehlenden Bibliotheken scheitert, bekommt `linux.yml` einen `apt-get install`-Schritt.

#!/bin/sh
# Installiert Audio-Konverter für den angemeldeten Benutzer (ohne root): Programm, Icon, Startmenü-Eintrag
set -e
cd "$(dirname "$0")"
install -Dm755 audio-konverter "$HOME/.local/bin/audio-konverter"
install -Dm644 audio-konverter.png "$HOME/.local/share/icons/hicolor/256x256/apps/audio-konverter.png"
mkdir -p "$HOME/.local/share/applications"
# Icon mit vollem Pfad: KDE nimmt beim Namen „audio-konverter“ sonst ein allgemeines Audio-Symbol
sed -e "s|^Exec=audio-konverter|Exec=$HOME/.local/bin/audio-konverter|" -e "s|^Icon=.*|Icon=$HOME/.local/share/icons/hicolor/256x256/apps/audio-konverter.png|" audio-konverter.desktop > "$HOME/.local/share/applications/audio-konverter.desktop"
echo "Installiert. Audio-Konverter steht jetzt im Startmenü."

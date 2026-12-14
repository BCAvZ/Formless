#!/bin/bash
# Formless — Steam Deck installer.
# Double-click this in Desktop Mode (choose "Execute"), or run: bash install.sh
# It copies the game to ~/Games/Formless, adds it to the app menu and, if
# Steam is running, adds it to your Steam library as a non-Steam game.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Games/Formless"

mkdir -p "$DEST"
cp "$HERE/Formless.x86_64" "$HERE/formless.png" "$DEST/"
chmod +x "$DEST/Formless.x86_64"   # Linux only runs files marked "executable"

# An app-menu entry (a .desktop file is Linux's version of a Start-menu shortcut).
APPS="$HOME/.local/share/applications"
mkdir -p "$APPS"
cat > "$APPS/formless.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Formless
Comment=A dream trying to become real
Exec="$DEST/Formless.x86_64"
Path=$DEST
Icon=$DEST/formless.png
Categories=Game;
Terminal=false
DESKTOP
chmod +x "$APPS/formless.desktop"

# SteamOS ships a helper that does "Add a Non-Steam Game" for us.
if command -v steamos-add-to-steam >/dev/null 2>&1; then
	steamos-add-to-steam "$APPS/formless.desktop" && ADDED=1 || true
fi

MSG="Formless is installed in $DEST."
if [ -n "$ADDED" ]; then
	MSG="$MSG It's in your Steam library now. Switch to Gaming Mode to play."
else
	MSG="$MSG Add it to Steam: right-click Formless in the app menu, then 'Add to Steam'."
fi
echo "$MSG"
command -v kdialog >/dev/null 2>&1 && kdialog --title "Formless" --msgbox "$MSG" || true

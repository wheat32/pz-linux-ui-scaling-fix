#!/bin/bash
# Renders the mod's images from the SVGs in this folder.
# Needs rsvg-convert (librsvg) and the "Noto Sans Condensed Black" font.
set -euo pipefail

art="$(cd "$(dirname "$0")" && pwd)"
root="$(dirname "$art")"
mod="$root/Contents/mods/LinuxUIScalingFix/42"

# Steam Workshop preview: must be a square 256 or 512 PNG under 1,000 KB.
rsvg-convert -w 512 -h 512 "$art/poster.svg" -o "$root/preview.png"
# Shown in the mod's details pane in the game's Mods menu.
rsvg-convert -w 512 -h 512 "$art/poster.svg" -o "$mod/poster.png"
# Shown next to the mod's name in the Mods menu list (drawn at about 28px).
rsvg-convert -w 64 -h 64 "$art/icon.svg" -o "$mod/icon.png"

echo "Rendered preview.png, poster.png and icon.png"

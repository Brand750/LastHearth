#!/usr/bin/env bash
# Copies the enemy frames from AshDeal's "Horror Pixel Art Enemy Pack"
# (https://ashdeal.itch.io) into the project's sprite atlases.
#
# Usage: scripts/setup_sprites.sh "/path/to/Horror Enemy Pack"
set -euo pipefail

PACK="${1:-}"
if [[ -z "$PACK" || ! -d "$PACK" ]]; then
  echo "Usage: $0 \"/path/to/Horror Enemy Pack\"" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS="$ROOT/LastHearth/Assets.xcassets"
missing=0

# pack folder -> project atlas
for pair in "Abomination:Abomination" "Catto:Catto" "Mad Ghost:MadGhost" "Mage:Mage"; do
  src="$PACK/${pair%%:*}"
  atlas="$ASSETS/${pair##*:}.spriteatlas"
  for imageset in "$atlas"/*.imageset; do
    name="$(basename "$imageset" .imageset).png"
    frame="$(find "$src" -name "$name" -print -quit)"
    if [[ -z "$frame" ]]; then
      echo "missing: ${pair%%:*}/$name" >&2
      missing=1
    else
      cp "$frame" "$imageset/$name"
    fi
  done
  echo "filled ${pair##*:}.spriteatlas"
done

exit $missing

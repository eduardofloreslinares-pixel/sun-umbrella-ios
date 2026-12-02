#!/bin/sh
# Generates the AppIcon PNGs at build time from the base64 icon data
# (AppIconData.part0..3), because binary PNGs cannot be pushed to the
# repo through the GitHub API. Runs before the Resources phase, so the
# asset catalog compiler sees the generated files.
set -e

SRC="${SRCROOT}/SunUmbrella"
ICONSET="$SRC/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$ICONSET"

TMPB64="${TMPDIR}/AppIconData.b64"
cat "$SRC/AppIconData.part0" "$SRC/AppIconData.part1" \
    "$SRC/AppIconData.part2" "$SRC/AppIconData.part3" > "$TMPB64"

# Decode base64 -> icon-1024.png (try macOS base64 -D, then GNU/base64 -d, then python3)
if base64 -D -i "$TMPB64" -o "$ICONSET/icon-1024.png" 2>/dev/null; then
  :
elif base64 -d "$TMPB64" > "$ICONSET/icon-1024.png" 2>/dev/null; then
  :
else
  python3 -c "import base64; open(\"$ICONSET/icon-1024.png\", 'wb').write(base64.b64decode(open(\"$TMPB64\").read()))"
fi

# Generate every size the AppIcon.appiconset Contents.json references.
for s in 20 29 40 58 60 76 80 87 120 152 167 180; do
  sips -z "$s" "$s" "$ICONSET/icon-1024.png" --out "$ICONSET/icon-$s.png" >/dev/null
done

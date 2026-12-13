#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ICON_SRC="${1:-}"
LOGO_SRC="${2:-}"

# Auto-detect from Downloads or Desktop if paths were not passed explicitly
if [[ -z "$ICON_SRC" ]]; then
  for candidate in \
    "$HOME/Downloads/outpopst_icon.png" \
    "$HOME/Downloads/outpost_icon.png" \
    "$HOME/Desktop/outpopst_icon.png" \
    "$HOME/Desktop/outpost_icon.png" \
    "$REPO_ROOT/app/assets/images/outpost_icon.png"; do
    if [[ -f "$candidate" ]]; then
      ICON_SRC="$candidate"
      break
    fi
  done
fi

if [[ -z "$LOGO_SRC" ]]; then
  for candidate in \
    "$HOME/Downloads/outpost.jpeg" \
    "$HOME/Downloads/outpost.jpg" \
    "$HOME/Downloads/outpost.png" \
    "$HOME/Desktop/outpost.jpeg" \
    "$HOME/Desktop/outpost.jpg" \
    "$HOME/Desktop/outpost.png" \
    "$REPO_ROOT/app/assets/images/outpost_logo.png"; do
    if [[ -f "$candidate" ]]; then
      LOGO_SRC="$candidate"
      break
    fi
  done
fi

if [[ -z "$ICON_SRC" || ! -f "$ICON_SRC" || -z "$LOGO_SRC" || ! -f "$LOGO_SRC" ]]; then
  echo "Usage: $0 <path/to/outpopst_icon.png> <path/to/outpost.jpeg>"
  echo "Could not auto-locate both logo files in ~/Downloads or ~/Desktop."
  exit 1
fi

echo "Using transparent icon: $ICON_SRC"
echo "Using white-bg logo:    $LOGO_SRC"

# 1. Flutter app assets
mkdir -p "$REPO_ROOT/app/assets/images"
sips -s format png "$ICON_SRC" --out "$REPO_ROOT/app/assets/images/outpost_icon.png" >/dev/null
sips -s format png "$LOGO_SRC" --out "$REPO_ROOT/app/assets/images/outpost_logo.png" >/dev/null

# 2. Next.js clinician dashboard assets & favicon
mkdir -p "$REPO_ROOT/dashboard/public"
cp "$REPO_ROOT/app/assets/images/outpost_icon.png" "$REPO_ROOT/dashboard/public/outpost-icon.png"
cp "$REPO_ROOT/app/assets/images/outpost_logo.png" "$REPO_ROOT/dashboard/public/outpost-logo.png"
sips -z 512 512 -s format png "$LOGO_SRC" --out "$REPO_ROOT/dashboard/app/icon.png" >/dev/null

# 3. Android legacy launcher icons (white-background logo) + adaptive foreground (transparent icon)
RES_DIR="$REPO_ROOT/app/android/app/src/main/res"

generate_density() {
  local density="$1"
  local legacy_px="$2"
  local fg_px="$3"
  mkdir -p "$RES_DIR/mipmap-$density"
  sips -z "$legacy_px" "$legacy_px" -s format png "$LOGO_SRC" \
    --out "$RES_DIR/mipmap-$density/ic_launcher.png" >/dev/null
  sips -z "$fg_px" "$fg_px" -s format png "$ICON_SRC" \
    --out "$RES_DIR/mipmap-$density/ic_launcher_foreground.png" >/dev/null
}

generate_density mdpi    48  108
generate_density hdpi    72  162
generate_density xhdpi   96  216
generate_density xxhdpi  144 324
generate_density xxxhdpi 192 432

# 4. Android Adaptive Icon XML (API 26+)
mkdir -p "$RES_DIR/mipmap-anydpi-v26" "$RES_DIR/values"
cat > "$RES_DIR/values/ic_launcher_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#FFFFFF</color>
</resources>
XML

cat > "$RES_DIR/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
XML

echo "Done! Generated Flutter assets, Dashboard logos/favicon, and Android adaptive + legacy launcher icons."

#!/usr/bin/env bash
set -euo pipefail
# Blender CPU proxies reconstructed from exact authored Godot geometry. Not
# direct Godot screenshots, actual runtime performance, or a release render.
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
output="${1:-$here/evidence/art-review}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
scratch="$(mktemp -d -t scrapstorm-sector-art.XXXXXXXX)"
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/world" "$scratch/assets/environment" "$scratch/home" "$scratch/geometry"
cp "$root/game/world/world.gd" "$scratch/world/"
cp "$root/game/assets/environment/"*.gdshader "$scratch/assets/environment/"
cp "$here/export_review_geometry.gd" "$scratch/"
cat > "$scratch/project.godot" <<'PROJECT'
config_version=5
[application]
config/name="ScrapStorm Environment Art Review"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
PROJECT
env HOME="$scratch/home" XDG_DATA_HOME="$scratch/home/data" \
 XDG_CONFIG_HOME="$scratch/home/config" XDG_CACHE_HOME="$scratch/home/cache" \
 SS_WORLD_REVIEW_DIR="$scratch/geometry" \
 godot --headless --path "$scratch" --script res://export_review_geometry.gd 2>&1 | tee "$output/export.log"
env HOME="$scratch/home" XDG_CONFIG_HOME="$scratch/home/config" \
 blender -b -t 6 --python "$here/render_review_blender.py" -- "$scratch/geometry" "$output" 2>&1 | tee "$output/blender.log"
for sector in 0 1 2 3 4; do
 test -s "$output/sector_${sector}_entry.png"
 test -s "$output/sector_${sector}_landmark.png"
done

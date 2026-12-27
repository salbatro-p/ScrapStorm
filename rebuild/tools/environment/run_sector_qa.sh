#!/usr/bin/env bash
set -euo pipefail
# Isolates Godot import/user state. No original saves or repo checkout changed.
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
output="${1:-$here/evidence}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
scratch="$(mktemp -d -t scrapstorm-sector-qa.XXXXXXXX)"
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/world" "$scratch/assets/environment" "$scratch/home"
cp "$root/game/world/world.gd" "$scratch/world/"
cp "$root/game/assets/environment/"*.gdshader "$scratch/assets/environment/"
cp "$here/sector_qa.gd" "$scratch/"
cat > "$scratch/project.godot" <<'PROJECT'
config_version=5
[application]
config/name="ScrapStorm Environment QA"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
PROJECT
env HOME="$scratch/home" XDG_DATA_HOME="$scratch/home/data" \
 XDG_CONFIG_HOME="$scratch/home/config" XDG_CACHE_HOME="$scratch/home/cache" \
 SS_WORLD_QA_REPORT="$output/sector-native-qa.json" \
 godot --headless --path "$scratch" --script res://sector_qa.gd 2>&1 | tee "$output/sector-native-qa.log"

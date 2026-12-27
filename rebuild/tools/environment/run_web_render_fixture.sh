#!/usr/bin/env bash
set -euo pipefail
# Actual Godot WebGL environment rendering. It deliberately uses an isolated
# fixture, not production saves/UI. Needs official Godot Web templates,
# Playwright and Chromium available locally. No external URL/remote connection.
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
template_dir="${GODOT_WEB_TEMPLATE_DIR:?Set path containing verified official web_nothreads_debug/release.zip}"
output="${1:-$here/evidence/webgl}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
template_dir="$(cd "$template_dir" && pwd)"
scratch="$(mktemp -d -t scrapstorm-sector-web.XXXXXXXX)"
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/project/world" "$scratch/project/assets/environment" \
 "$scratch/home/data/godot/export_templates/4.8.stable" "$scratch/home/cache" "$scratch/home/config" "$scratch/web"
cp "$root/game/world/world.gd" "$scratch/project/world/"
cp "$root/game/assets/environment/"*.gdshader "$scratch/project/assets/environment/"
cp "$here/world_render_fixture.gd" "$scratch/project/"
cp "$template_dir/"web_nothreads_{debug,release}.zip "$scratch/home/data/godot/export_templates/4.8.stable/"
cat > "$scratch/project/main.tscn" <<'SCENE'
[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://world_render_fixture.gd" id="1"]
[node name="WorldRenderReview" type="Node3D"]
script = ExtResource("1")
SCENE
cat > "$scratch/project/project.godot" <<'PROJECT'
config_version=5
[application]
config/name="ScrapStorm Environment Fixture"
run/main_scene="res://main.tscn"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
anti_aliasing/quality/msaa_3d=1
textures/vram_compression/import_etc2_astc=true
PROJECT
cat > "$scratch/project/export_presets.cfg" <<PRESET
[preset.0]
name="Web QA"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="$scratch/web/index.html"
encrypt_pck=false
encrypt_directory=false
script_export_mode=2
[preset.0.options]
custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
PRESET
gexec() {
 env HOME="$scratch/home" XDG_DATA_HOME="$scratch/home/data" \
  XDG_CONFIG_HOME="$scratch/home/config" XDG_CACHE_HOME="$scratch/home/cache" godot "$@"
}
gexec --headless --path "$scratch/project" --editor --import 2>&1 | tee "$output/import.log"
gexec --headless --path "$scratch/project" --export-release "Web QA" "$scratch/web/index.html" 2>&1 | tee "$output/export.log"
node "$here/web_render_fixture.cjs" "$scratch/web" "$output" 2>&1 | tee "$output/capture.log"

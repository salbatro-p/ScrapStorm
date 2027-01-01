#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Exact source-only historical files must be fetched from the commit/path combinations in
# report. The original licensed mesh is not embedded. Pass its downloaded path as argument.
ORIG="$1"
test "$(sha256sum "$ORIG" | awk '{print $1}')" = "47a30b3d2da16c440e83a6a0b198fed61e6ef27e7069c7ec25597864daa9c501"
mkdir -p replay/scrap-v97 replay/scrap-v103
cp "$ORIG" replay/scrap-v97/humanoid-robot-in-t-pose.glb
python - <<'PY'
from pathlib import Path
for n in ('build_saqr_v100_native_study.py','build_saqr_v102_pose.py','build_v103.py','build_v104.py','build_v105.py'):
 p=Path(n);dest=Path('replay')/('scrap-v97' if 'saqr' in n else 'scrap-v103')/n
 # Render-only no-op for recovery of historical data; newly matched images generated separately.
 dest.write_text(p.read_text().replace('bpy.ops.render.render(write_still=True)','None'))
PY
for pair in 'scrap-v97 build_saqr_v100_native_study.py' 'scrap-v97 build_saqr_v102_pose.py' 'scrap-v103 build_v103.py' 'scrap-v103 build_v104.py' 'scrap-v103 build_v105.py'; do
 read -r dir file <<< "$pair"
 blender -b -t 2 -P "replay/$dir/$file" > "replay/$file.log" 2>&1
 if grep -q Traceback "replay/$file.log"; then exit 1; fi
done
for pair in 'build_v106.py' 'refine_v107.py' 'refine_v108.py' 'audit_reopen_v106_v108.py'; do
 blender -b -t 2 -P "$pair" > "$pair.log" 2>&1
 if grep -q Traceback "$pair.log"; then exit 1; fi
done
blender -b -t 2 -P render_matched.py -- replay/scrap-v103/v105-native-fitted-shell.blend baseline-v105
blender -b -t 2 -P render_matched.py -- v106-rescue-panels.blend v106
blender -b -t 2 -P render_selected.py -- v107-shoulders-pelvis.blend v107
blender -b -t 2 -P render_matched.py -- v108-fitted-collar-thighs.blend v108

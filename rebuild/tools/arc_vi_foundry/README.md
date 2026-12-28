# Original Arc VI production tools
- `build_foldframe_armor.py`: run with Blender Python (`FOLD_ARMOR_OUT` names the destination GLB, `FOLD_ARMOR_MOBILE=1` selects original authored mobile variant).
- `build_palimpsest.py` imports the adjacent `build_characters.py` helper; `SCRAP_CHARACTER_OUT` points to output directory. The existing mobile actor preparation is in `tools/characters`.
- `build_foundry_finishes.py`: Python + Pillow/NumPy; `FOUNDRY_FINISH_OUT` destination directory.
- `generate_foundry_sfx.py`: Python + NumPy; `FOUNDRY_AUDIO_OUT` destination. All created WAVs are original **non-musical** events/ambience.
- `*_capture.cjs`: actual local Chromium/WebGL QA with Playwright. These are diagnostic fixture captures and are not claims of physical Android performance. The fixture scenes are excluded from the gameplay export by the project preset.

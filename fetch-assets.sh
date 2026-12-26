#!/bin/bash
# Fetch KayKit CC0 assets (see CREDITS.md) into app/src/main/assets
set -e
cd "$(dirname "$0")"
TMP=$(mktemp -d)
clone(){ git clone --depth 1 -q https://github.com/KayKit-Game-Assets/$1 $TMP/$1; }
for r in KayKit-City-Builder-Bits-1.0 KayKit-Halloween-Bits-1.0 KayKit-Character-Pack-Skeletons-1.0 KayKit-Character-Pack-Adventures-1.0 KayKit-Space-Base-Bits-1.0 KayKit-Dungeon-Remastered-1.0; do clone $r; done
mkdir -p app/src/main/assets/{city,spooky,space,actors,dungeon}
find $TMP/KayKit-City-Builder-Bits-1.0 -iname '*.obj' -exec cp {} app/src/main/assets/city/ \;
cp $(find $TMP/KayKit-City-Builder-Bits-1.0 -iname '*texture*.png' | head -1) app/src/main/assets/city/atlas.png
find $TMP/KayKit-Halloween-Bits-1.0 -iname '*.obj' -exec cp {} app/src/main/assets/spooky/ \;
cp $(find $TMP/KayKit-Halloween-Bits-1.0 -iname '*texture*.png' | head -1) app/src/main/assets/spooky/atlas.png
find $TMP/KayKit-Space-Base-Bits-1.0 -iname '*.obj' -exec cp {} app/src/main/assets/space/ \;
cp $(find $TMP/KayKit-Space-Base-Bits-1.0 -iname '*texture*.png' | head -1) app/src/main/assets/space/atlas.png
for f in Skeleton_Minion Skeleton_Warrior Skeleton_Rogue Skeleton_Mage; do
  cp $(find $TMP/KayKit-Character-Pack-Skeletons-1.0 -iname "$f.glb" | head -1) app/src/main/assets/actors/; done
for f in Barbarian Knight Mage Rogue Rogue_Hooded; do
  cp $(find $TMP/KayKit-Character-Pack-Adventures-1.0 -iname "$f.glb" | head -1) app/src/main/assets/actors/; done
echo "assets ready:"; du -sh app/src/main/assets/*
for f in banner_red banner_blue barrel_large barrel_small chest chest_gold coin_stack_large box_large box_stacked chair pillar torch torch_mounted; do
  cp $(find $TMP/KayKit-Dungeon-Remastered-1.0 -iname "$f.obj" | head -1) app/src/main/assets/dungeon/; done
cp $(find $TMP/KayKit-Dungeon-Remastered-1.0 -iname 'dungeon_texture.png' | head -1) app/src/main/assets/dungeon/atlas.png

# --- Kenney Factory Kit 3.0 + Space Station Kit 1.0 (CC0, License.txt verified
# 2026-12-26) and KayKit Furniture Bits 1.0 (CC0) ---
# Official pages: https://kenney.nl/assets/factory-kit
#                 https://kenney.nl/assets/space-station-kit
# kenney.nl exposes no direct zip URL to scripts, so the Kenney packs are
# sparse-cloned from a GitHub mirror of Kenney's OpenGameArt zips
# (zuujis-cc0/opengameart-kenney-3d-art, dirs factory-kit + space-station-kit).
git clone --depth 1 -q https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0 $TMP/KayKit-Furniture-Bits-1.0
git clone --depth 1 -q --filter=blob:none --sparse https://github.com/zuujis-cc0/opengameart-kenney-3d-art $TMP/kenney-mirror
git -C $TMP/kenney-mirror sparse-checkout set factory-kit space-station-kit
mkdir -p app/src/main/assets/{factory,station,furniture}
FACTORY="$TMP/kenney-mirror/factory-kit/kenney_factory-kit_3.0/Models/OBJ format"
for m in machine machine-bed machine-fortified machine-window machine-window-bar conveyor conveyor-stripe conveyor-corner conveyor-long conveyor-bars conveyor-sides conveyor-cross crane crane-lift crane-magnet robot-arm-a robot-arm-b hopper-round hopper-high-round hopper-square cog-a cog-b cog-c cog-d pipe-large pipe-large-bend pipe-large-valve pipe-glass-large piston-round scanner-high scanner-low screen-panel-wide screen-flat box-large box-small catwalk-straight catwalk-stairs structure-wall structure-doorway warning-traffic; do
  cp "$FACTORY/$m.obj" app/src/main/assets/factory/; done
cp "$FACTORY/Textures/colormap.png" app/src/main/assets/factory/atlas.png
STATION="$TMP/kenney-mirror/space-station-kit/kenney_space-station-kit/Models/OBJ format"
for m in computer computer-wide computer-system computer-screen display-wall display-wall-wide container container-tall container-wide container-flat door-single-closed door-double-closed wall wall-corner wall-window wall-door wall-pillar wall-switch floor floor-panel floor-detail stairs table table-large table-display table-display-planet chair chair-cushion bed-single bed-double pipe pipe-bend pipe-ring structure structure-panel structure-barrier balcony-floor balcony-rail skip rocks; do
  cp "$STATION/$m.obj" app/src/main/assets/station/; done
cp "$STATION/Textures/colormap.png" app/src/main/assets/station/atlas.png
FURN=$TMP/KayKit-Furniture-Bits-1.0/addons/kaykit_furniture_bits/Assets
for m in armchair armchair_pillows bed_double_A bed_double_B bed_single_A bed_single_B book_set book_single cabinet_medium cabinet_medium_decorated cabinet_small cactus_medium_A cactus_small_A chair_A chair_A_wood chair_B chair_C chair_stool couch couch_pillows lamp_standing lamp_table pictureframe_large_A pictureframe_medium pictureframe_small_A pictureframe_standing_A pillow_A pillow_B rug_oval_A rug_rectangle_A rug_rectangle_stripes_A shelf_A_big shelf_A_small shelf_B_large shelf_B_large_decorated shelf_B_small table_low table_medium table_medium_long table_small; do
  cp "$FURN/obj/$m.obj" app/src/main/assets/furniture/; done
cp "$FURN/texture/furniturebits_texture.png" app/src/main/assets/furniture/atlas.png
echo "factory/station/furniture ready:"; du -sh app/src/main/assets/{factory,station,furniture}

# --- KayKit Prototype Bits 1.0 (CC0, LICENSE.txt in repo root verified
# 2026-12-27: "License: (Creative Commons Zero, CC0)") ---
# Scrapyard / ship cargo-hold props: barrels, crates, cans, coins, pallets,
# bulkhead doors/walls/pillars, floors, targets.
git clone --depth 1 -q https://github.com/KayKit-Game-Assets/KayKit-Prototype-Bits-1.0 $TMP/KayKit-Prototype-Bits-1.0
mkdir -p app/src/main/assets/scrap
SCRAP=$TMP/KayKit-Prototype-Bits-1.0/addons/kaykit_prototype_bits/Assets
for m in Barrel_A Barrel_B Barrel_C Box_A Box_B Box_C Can_A Can_B Coin_A Coin_B Coin_C Door_A Door_A_Decorated Door_B Floor Floor_Dirt Pallet_Large Pallet_Small Pallet_Small_Decorated_A Pallet_Small_Decorated_B Pillar_A Pillar_B Primitive_Beam Primitive_Cube Primitive_Doorway Primitive_Floor_Hole Primitive_Slope Primitive_Stairs Primitive_Wall Primitive_Window Wall Wall_Decorated Wall_Doorway Wall_Half Wall_Target Wall_Window_Closed Wall_Window_Open target target_small target_stand_A; do
  cp "$SCRAP/obj/$m.obj" app/src/main/assets/scrap/; done
cp "$SCRAP/obj/prototypebits_texture.png" app/src/main/assets/scrap/atlas.png
echo "scrap ready:"; du -sh app/src/main/assets/scrap

# ScrapStorm — AAA Goal Plan (2026-12-26)

Goal stated by user: deep world, AAA quality as target, free AAA-quality assets,
3D models/environments/characters/villains/monsters, high graphics,
AAA programming secrets, full UI/UX via precise big-game analysis.
Honest frame: AAA is the direction/standard, Galaxy M12 is the budget,
playtest verdict decides. Never claim device-verified.

## Phases
1. Audit + local build (JDK17/Android SDK/Gradle local, no Actions minutes)
2. Bug fixes + verification layers (unit/content/E2E/visual/performance)
3. Assets: KayKit City/Halloween/Skeletons/Adventurers/Space Base (CC0 verified)
   Next: Resource Bits, Dungeon, Kenney Factory/Industrial, Quaternius robots/turrets
4. World depth: districts, roof structure, props density, NPC life, weather/particles,
   day-night, landmarks, secrets, lore shards
5. Gameplay: boss phases + boss bar, enemy AI states, damage numbers, hit feedback,
   combos, upgrades, quests/objectives, minimap/compass
6. UI/UX: HUD grammar (top-left HP, top-center boss, bottom-right skills arc,
   floating joystick), menus, shop cards, settings, tutorial prompts
7. Graphics: fog, lamp, glow, MSAA, shadows (blob), post tint, particles pooled
8. Repo: private salbatro-p/ScrapStorm, push source + docs (assets fetched by script/CI)

## Verification each round
- compile + assembleDebug local
- APK contents/size/permissions check (aapt)
- static audit grep (TODO, null paths, div0)
- unit tests for pure logic where extracted
- visual: emulator/screenshot if possible, else honest not-tested
- M12 install/fps/touch/grip = user playtest only

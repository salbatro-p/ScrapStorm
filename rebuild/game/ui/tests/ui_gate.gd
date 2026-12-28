extends SceneTree
## Native Godot UI structure, responsive hit-target, and routed input regression gate.
## Run: godot --headless --path game --script res://ui/tests/ui_gate.gd
const Hud = preload("res://ui/hud.gd")
const CampaignCatalog=preload("res://gameplay/campaign.gd")
var checks := 0
var failures: Array[String] = []
var diagnostics: Array[Dictionary] = []
var action_log: Array[Array] = []
var vp: SubViewport
var ui: CanvasLayer
var witness: InputWitness

class InputWitness extends Node:
	var touches: Array[Dictionary] = []
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			touches.append({"index": event.index, "pressed": event.pressed})
		elif event is InputEventScreenDrag:
			touches.append({"index": event.index, "drag": true})

## A view-only fixture simulates an accepted controller response; it never
## claims a disk commit. The native Main settings gate covers that contract.
func _fixture_accept_preference(name:String,value:Variant)->void:
	if name=="touch_layout":return # this existing test explicitly checks pending then commit
	var accepted:Variant=CampaignCatalog.normalized_setting(name,value)
	if accepted==null:return
	if name=="difficulty":accepted=["easy","normal","hard"][int(accepted)]
	ui.set_runtime_preferences({name:accepted})

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, context: String) -> void:
	checks += 1
	if not condition:
		failures.append(context)
		printerr("FAIL: ", context)

func _controls(c: Node) -> Array[Control]:
	var a: Array[Control] = []
	if c is Control:
		a.append(c)
	for child: Node in c.get_children():
		a.append_array(_controls(child))
	return a

func _glyphs(font: Font, text: String) -> bool:
	for i: int in range(text.length()):
		var c := text.unicode_at(i)
		if c > 32 and not font.has_char(c):
			return false
	return true

func _actual_rect(c: Control) -> Rect2:
	var t := c.get_global_transform_with_canvas()
	var a := t * Vector2.ZERO
	var z := t * c.size
	return Rect2(a, z - a)

func _find_button(action_name: String, value: Variant = null, exact_value := false) -> Button:
	for b: Button in ui._buttons:
		if not is_instance_valid(b) or not b.visible:
			continue
		if str(b.get_meta("action_name")) != action_name:
			continue
		if exact_value:
			if not b.has_meta("action_value") or b.get_meta("action_value") != value:
				continue
		return b
	return null

func _check_layout(tag: String, mobile := true) -> void:
	var boundary := Rect2(Vector2.ZERO, Vector2(vp.size))
	var visible_btns: Array[Button] = []
	var text_risks: Array[Dictionary] = []
	for b: Button in ui._buttons:
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue
		visible_btns.append(b)
		check(not b.accessibility_name.strip_edges().is_empty(), "%s named control %s" % [tag, b.name])
		var r := _actual_rect(b)
		check(boundary.grow(1.0).encloses(r), "%s bounds %s %s" % [tag, b.name, r])
		if mobile:
			check(r.size.x >= 47.9 and r.size.y >= 47.9, "%s touch target %s %s" % [tag, b.name, r.size])
		if not b.text.is_empty():
			check(_glyphs(b.get_theme_font("font"), b.text), "%s button font covers %s" % [tag, b.text])
			var min_size := b.get_minimum_size()
			check(min_size.x <= b.size.x + 2 and min_size.y <= b.size.y + 2, "%s button minimum %s %s > %s" % [tag, b.name, min_size, b.size])
	for i: int in range(visible_btns.size()):
		for j: int in range(i + 1, visible_btns.size()):
			var intersect := _actual_rect(visible_btns[i]).intersection(_actual_rect(visible_btns[j]))
			check(intersect.size.x * intersect.size.y <= 1.0, "%s overlapping %s & %s (%s)" % [tag, visible_btns[i].name, visible_btns[j].name, intersect.size])
	for control: Control in _controls(ui._frame):
		if not control.is_visible_in_tree() or not control is Label:
			continue
		var l: Label = control
		if l.text.is_empty():
			continue
		check(boundary.grow(1.0).encloses(_actual_rect(l)), "%s label bounds %s %s" % [tag, l.text, _actual_rect(l)])
		check(_glyphs(l.get_theme_font("font"), l.text), "%s label font covers %s" % [tag, l.text])
		if l.clip_text and l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.text.contains("\n"):
			var f := l.get_theme_font("font")
			var font_size := l.get_theme_font_size("font_size")
			var measured := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
			if measured.x > l.size.x + 1.5:
				text_risks.append({"text": l.text, "measured": measured.x, "available": l.size.x, "overflow": measured.x - l.size.x})
		if l.has_method("get_visible_line_count") and l.visible_characters == -1 and l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			var total: int = l.get_line_count()
			var visible: int = l.get_visible_line_count()
			if total > visible:
				text_risks.append({"text": l.text, "wrapped_lines": total, "visible_lines": visible})
	diagnostics.append({"screen": tag, "buttons": visible_btns.size(), "text_risks": text_risks})
	check(text_risks.is_empty(), "%s text overflow: %s" % [tag, text_risks])

func _tap(action_name: String, value: Variant = null, exact_value := false, finger := 1) -> void:
	var b := _find_button(action_name, value, exact_value)
	check(is_instance_valid(b), "tap target %s / %s exists" % [action_name, str(value)])
	if not is_instance_valid(b):
		return
	var p := _actual_rect(b).get_center()
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = p
	e.pressed = true
	vp.push_input(e, true)
	await process_frame
	var release := InputEventScreenTouch.new()
	release.index = finger
	release.position = p
	release.pressed = false
	vp.push_input(release, true)
	await process_frame

func _mouse_click(action_name: String, value: Variant = null, exact_value := false) -> void:
	var b := _find_button(action_name, value, exact_value)
	check(is_instance_valid(b), "mouse target " + action_name)
	if not is_instance_valid(b):
		return
	var p := _actual_rect(b).get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = p
	vp.push_input(motion, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p
	vp.push_input(e, true)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = p
	vp.push_input(release, true)
	await process_frame

func _items(lang: String) -> Array:
	var ids := ["armor", "conductor", "shield", "cannon", "chronometer", "meteor", "battery", "repair", "collector"]
	var en_titles := ["Reinforced armor", "Pulse conductor", "Scrap shield", "Arc cannon", "Chronometer", "Meteor", "Ion reservoir", "Recovery weave", "Salvage field"]
	var ar_titles := ["هيكل مقوى", "موصل النبضة", "درع الخردة", "مدفع الشرارة", "مقياس الزمن", "نيزك", "خزان الأيونات", "نسيج الإصلاح", "مجال الخردة"]
	var ret: Array = []
	for i: int in range(ids.size()):
		ret.append({"id": ids[i], "title": ar_titles[i] if lang == "ar" else en_titles[i], "description": "تطوير القوة والقدرات بشكل دائم." if lang == "ar" else "Recover power and improve your survival.", "cost": 10 if i == 1 else 15 + i * 15, "level": 3 if i == 1 else i % 2, "limit": 3})
	return ret

func _sample(lang: String) -> Dictionary:
	return {
		"hp": 84, "max_hp": 120, "energy": 48, "max_energy": 100, "scrap": 58,
		"chapter": 1, "chapter_title": "الإرسال الأول" if lang == "ar" else "The Transmission",
		"objective": "استعد ثلاث شظايا من الممرات" if lang == "ar" else "Recover three shards",
		"objective_done": 2, "objective_total": 3,
		"sector": "مدينة الحديد" if lang == "ar" else "Iron City",
		"prompt": "افتح بوابة القطاع" if lang == "ar" else "Open sector gate",
		"status": "تمت استعادة الشرارة" if lang == "ar" else "SHARD RECOVERED",
		"radio_speaker": "الصندوق الأسود" if lang == "ar" else "BLACK BOX",
		"radio_line": "ظهرت إشارة غريبة من الأرشيف." if lang == "ar" else "An unknown signal has emerged from the archive.",
		"lore_count": 2,
		"cooldowns": {"attack": 0.0, "pulse": {"remaining": 2.4, "max": 5.0}, "sprint": 1.5},
		"unlocks": {"slow": true, "meteor": true},
		"boss_hp": 73, "boss_max_hp": 100, "boss_name": "قفل الصدأ" if lang == "ar" else "THE RUST LOCK",
		"waypoint_label": "الشظية التالية" if lang == "ar" else "Next shard",
		"waypoint_distance": 32.0, "waypoint_bearing": 0.72,
		"target_name": "قفل الحراسة" if lang == "ar" else "Guard Lock", "target_hp": 38, "target_max_hp": 100,
		"held_scrap": true, "lamp_available": true, "lamp_on": true, "camera": "tpp", "camera_transition": 0.5
	}

func _layout_cases(size: Vector2i, lang: String, mobile := true) -> void:
	vp.size = size
	await process_frame
	ui.set_touch_controls(mobile)
	ui.set_language(lang)
	var pfx := "%dx%d/%s/%s" % [size.x, size.y, lang, "touch" if mobile else "desktop"]
	ui.show_menu(false)
	await process_frame
	_check_layout(pfx + "/menu-fresh", mobile)
	check(_find_button("continue") == null, pfx + " continue hidden with no save")
	check(ui._menu_has_art == ResourceLoader.exists("res://assets/ui/title_art.jpg"), pfx + " optional title-art availability/fallback")
	ui.show_menu(true)
	await process_frame
	_check_layout(pfx + "/menu-progress", mobile)
	check(is_instance_valid(_find_button("continue")), pfx + " continue available")
	ui.show_challenge()
	await process_frame
	_check_layout(pfx + "/challenge", mobile)
	ui.show_menu(true)
	ui._dispatch("new_game_confirm", null)
	await process_frame
	_check_layout(pfx + "/restart-confirmation", mobile)
	ui.show_settings()
	await process_frame
	_check_layout(pfx + "/settings-general", mobile)
	ui._dispatch("settings_display", null)
	await process_frame
	_check_layout(pfx + "/settings-display", mobile)
	ui.set_runtime_preferences({"graphics": "performance", "sensitivity": "high", "volume": 50, "haptics": false})
	await process_frame
	_check_layout(pfx + "/settings-display-selected", mobile)
	ui.set_runtime_preferences({"graphics": "balanced", "sensitivity": "normal", "volume": 100, "haptics": true})
	ui._dispatch("settings_comfort",null)
	await process_frame
	_check_layout(pfx+"/settings-comfort",mobile)
	ui.set_runtime_preferences({"reduced_motion":true,"reticle":"contrast"})
	await process_frame
	_check_layout(pfx+"/settings-comfort-selected",mobile)
	ui.set_runtime_preferences({"reduced_motion":false,"reticle":"standard"})
	ui.show_chapter(1, "الإرسال الأول" if lang == "ar" else "THE FIRST TRANSMISSION", "ثلاثة قرون من العزلة. محيت إحدى عشرة ذاكرة. الآن يستيقظ صقر ويعثر على الإرسال المجهول داخل السفينة." if lang == "ar" else "Three centuries beneath a sealed hull. Eleven memories have been erased. Saqr awakens to an unknown signal inside the ship.")
	await process_frame
	_check_layout(pfx + "/chapter", mobile)
	ui.show_game()
	ui.update_hud(_sample(lang))
	ui.set_touch_move(Vector2(0.45, -0.6))
	await process_frame
	_check_layout(pfx + "/game", mobile)
	check(ui._hud["hp"].value == 84.0, pfx + " hp binding")
	check(ui._hud["energy"].value == 48.0, pfx + " energy binding")
	check(ui._hud["progress"].value == 2.0, pfx + " objective binding")
	ui.update_hud({"objective_done": 7, "objective_total": 0})
	check(not ui._hud["progress"].visible and ui._hud["progress_text"].text.contains("7"), pfx + " open challenge score not misleading progress")
	ui.update_hud({"objective_done": 0, "objective_total": 0})
	check(not ui._hud["progress_text"].visible, pfx + " free roam hides empty progress")
	ui.update_hud(_sample(lang))
	check(ui._hud["camera_mode"].text == "TPP" and ui._hud["camera_progress"].visible and is_equal_approx(ui._hud["camera_progress"].value, 0.5), pfx + " live camera mode and transition")
	ui.update_hud({"camera": "fpp", "camera_transition": 1.0})
	check(ui.camera_mode == "fpp" and ui._hud["camera_mode"].text == "FPP" and not ui._hud["camera_progress"].visible, pfx + " completed camera state")
	ui.update_hud(_sample(lang))
	check(ui._hud["boss"].visible, pfx + " boss visible")
	check(ui._hud["radio_panel"].visible, pfx + " radio subtitle visible")
	check(ui._hud["radio_line"].get_visible_line_count() > 0, pfx + " radio line fit")
	check(ui._hud["nav"].visible, pfx + " waypoint visible")
	check(ui._hud["target_panel"].visible and ui._hud["target_bar"].value == 38, pfx + " aimed target info")
	check(ui._abilities["attack"]["caption"].text == ("ارمِ" if lang == "ar" else "THROW"), pfx + " held scrap attack caption")
	check(is_instance_valid(_find_button("lamp")), pfx + " lamp visible in horror")
	check(ui._abilities["lamp"]["status"].text.contains("ON") or ui._abilities["lamp"]["status"].text.contains("مضاء"), pfx + " lamp status")
	var frame_children: int = ui._frame.get_child_count()
	var lamp_before: Button = _find_button("lamp")
	ui.update_hud({"lamp_on": false, "held_scrap": false, "target_name": "", "target_hp": 0})
	check(ui._frame.get_child_count() == frame_children and _find_button("lamp") == lamp_before, pfx + " lamp toggle avoids rebuild")
	check(not ui._hud["target_panel"].visible, pfx + " target panel hidden without aim")
	ui.update_hud(_sample(lang))
	check(absf(ui._hud["nav"].bearing - 0.72) < 0.01, pfx + " bearing bound")
	if mobile:
		check(ui._hud["move_guide"].travel.distance_to(Vector2(0.45, -0.6)) < 0.01, pfx + " joystick bound")
		check(not ui.owns_pointer(Vector2(0.1 * size.x, 0.85 * size.y)), pfx + " move drag not intercepted")
	check(not ui.owns_pointer(Vector2(size) * 0.5), pfx + " look center not intercepted")
	check(ui.owns_pointer(_actual_rect(_find_button("attack")).get_center()), pfx + " attack is owned")
	check(_find_button("pulse").disabled, pfx + " cooldown locks pulse")
	ui.update_hud({"cooldowns": {"attack": 0.21, "shield": 4.0}, "cooldown_max": {"arc": 0.42, "shield": 8.0}, "shield": true})
	check(absf(ui._abilities["attack"]["dial"].amount - 0.5) < 0.01, pfx + " true arc maximum cooldown fraction")
	check(ui._abilities["shield"]["status"].text == ("نشط" if lang == "ar" else "ACTIVE"), pfx + " shield activation feedback")
	ui.update_hud(_sample(lang))
	ui.update_hud({"shield": false})
	ui.show_pause()
	await process_frame
	_check_layout(pfx + "/pause", mobile)
	ui.show_shop(_items(lang), 58)
	await process_frame
	_check_layout(pfx + "/shop", mobile)
	check(_find_button("buy","conductor",true).disabled, pfx + " max-level purchase disabled")
	ui._dispatch("shop_next", null)
	await process_frame
	_check_layout(pfx + "/shop-page2", mobile)
	check(is_instance_valid(_find_button("buy","battery",true)), pfx + " battery on second page")
	ui.show_ending("مصير السفينة بين يديك. عشرة آلاف نائم ينتظرون قرارك." if lang == "ar" else "Beyond the ceiling a blue planet appears. Ten thousand sleeping people wait for your decision.")
	await process_frame
	_check_layout(pfx + "/ending", mobile)
	ui.show_notice("نجحت المهمة" if lang == "ar" else "SECTOR CLEARED", "وصلت إلى نقطة التفتيش التالية." if lang == "ar" else "You recovered the last shard in this sector.", "استمر" if lang == "ar" else "CONTINUE", "chapter_begin", 2)
	await process_frame
	_check_layout(pfx + "/notice", mobile)
	ui.show_cinematic("إشارة مجهولة تتنقل داخل السفينة." if lang == "ar" else "An unknown signal moves across the ship.", 0.28, true)
	await process_frame
	_check_layout(pfx + "/cinematic", mobile)
	check(is_instance_valid(_find_button("cinematic_skip")), pfx + " cinematic skip visible")
	var skip: Button = _find_button("cinematic_skip")
	var frame_size: int = ui._frame.get_child_count()
	ui.show_cinematic("ذاكرة ممسوحة." if lang == "ar" else "Memory purged.", 0.62, true)
	check(_find_button("cinematic_skip") == skip and ui._frame.get_child_count() == frame_size, pfx + " cinematic updates in place")
	check(absf(ui._hud["cinematic_progress"].value - 0.62) < 0.001, pfx + " cinematic progress bound")
	ui.show_cinematic("ذاكرة ممسوحة." if lang == "ar" else "Memory purged.", 0.8, false)
	_check_layout(pfx + "/cinematic-locked", mobile)
	check(_find_button("cinematic_skip") == null, pfx + " cinematic skip hidden when disabled")

func _input_cases() -> void:
	vp.size = Vector2i(1280, 720)
	await process_frame
	ui.set_language("en")
	ui.set_touch_controls(true)
	ui.show_menu(true)
	await process_frame
	action_log.clear()
	await _tap("new_game_confirm")
	check(ui.screen == "new_confirm", "new game asks confirmation before event")
	check(action_log.is_empty(), "restart choice does not emit early")
	await _tap("menu_cancel")
	check(ui.screen == "menu", "cancel preserves save-backed menu")
	await _tap("new_game_confirm")
	await _tap("new_game")
	check(action_log == [["new_game", null]], "only confirmed restart emits")
	ui.show_menu(false)
	action_log.clear()
	await _tap("challenge_menu")
	check(ui.screen == "challenge", "challenge picker opens")
	await _tap("challenge", "free", true)
	check(action_log == [["challenge", "free"]], "free roam action")
	ui.show_challenge()
	action_log.clear()
	await _tap("challenge", "time", true)
	check(action_log == [["challenge", "time"]], "time trial action")
	ui.show_challenge()
	action_log.clear()
	await _tap("challenge", "terror", true)
	check(action_log == [["challenge", "terror"]], "terror action")
	ui.show_settings()
	action_log.clear()
	await _tap("language", "ar", true)
	check(ui.language == "ar" and action_log == [["language", "ar"]], "language touch selects Arabic")
	action_log.clear()
	await _tap("difficulty", "hard", true)
	check(ui.difficulty == "hard" and action_log == [["difficulty", "hard"]], "difficulty event")
	action_log.clear()
	await _tap("camera", "fpp", true)
	check(ui.camera_mode == "fpp" and action_log == [["camera", "fpp"]], "camera event")
	action_log.clear()
	await _tap("settings_display")
	check(ui._settings_page == "display" and action_log.is_empty(), "display settings tab UI-only navigation")
	await _tap("graphics", "quality", true)
	check(ui.graphics_mode == "quality" and action_log == [["graphics", "quality"]], "graphics choice event")
	action_log.clear()
	await _tap("sensitivity", "high", true)
	check(ui.sensitivity_mode == "high" and action_log == [["sensitivity", "high"]], "sensitivity event")
	action_log.clear()
	await _tap("touch_layout", "left_aim", true)
	check(action_log == [["touch_layout", "left_aim"]] and ui.touch_layout=="right_aim", "layout requests persistence before applying")
	action_log.clear()
	ui.set_runtime_preferences({"touch_layout":"left_aim"})
	check(ui.touch_layout=="left_aim" and action_log.is_empty(),"committed layout restores without action")
	ui.set_runtime_preferences({"touch_layout":"right_aim"})
	await _tap("haptics", false, true)
	check(not ui.haptics_enabled and action_log == [["haptics", false]], "haptics event bool")
	action_log.clear()
	await _tap("settings_audio")
	check(ui._settings_page=="audio" and action_log.is_empty(),"dedicated Sound Mix page")
	await _tap("volume", 50, true)
	check(ui.master_volume == 50 and action_log == [["volume", 50]], "volume event int")
	action_log.clear()
	ui.set_runtime_preferences({"graphics": "performance", "sensitivity": "low", "volume": 0, "haptics": true})
	check(action_log.is_empty() and ui.graphics_mode == "performance" and ui.sensitivity_mode == "low" and ui.master_volume == 0 and ui.haptics_enabled, "restoring runtime preferences does not emit")
	await _tap("settings_comfort")
	check(ui._settings_page=="comfort" and action_log.is_empty(),"comfort tab UI-only navigation")
	await _tap("reduced_motion",true,true)
	check(ui.reduced_motion and action_log==[["reduced_motion",true]],"reduced motion actual touch event")
	action_log.clear()
	await _tap("reticle","focus",true)
	check(ui.reticle_style=="focus" and action_log==[["reticle","focus"]],"focus dot actual touch event")
	action_log.clear()
	await _tap("reticle","contrast",true)
	check(ui.reticle_style=="contrast" and action_log==[["reticle","contrast"]],"contrast reticle actual touch event")
	action_log.clear()
	ui.set_runtime_preferences({"reduced_motion":false,"reticle":"standard"})
	check(not ui.reduced_motion and ui.reticle_style=="standard" and action_log.is_empty(),"accessibility preferences restore without events")
	await _tap("settings_general")
	check(ui._settings_page == "general" and action_log.is_empty(), "general settings tab back")
	ui.set_language("en")
	ui.show_game()
	ui.update_hud(_sample("en"))
	action_log.clear()
	witness.touches.clear()
	var movement := InputEventScreenTouch.new()
	movement.index = 3
	movement.position = Vector2(110, 606)
	movement.pressed = true
	vp.push_input(movement, true)
	await process_frame
	var b := _find_button("attack")
	var hold := InputEventScreenTouch.new()
	hold.index = 4
	hold.position = _actual_rect(b).get_center()
	hold.pressed = true
	vp.push_input(hold, true)
	await process_frame
	check(action_log == [["attack_hold", true]], "attack hold begins while move held")
	var motion := InputEventScreenDrag.new()
	motion.index = 3
	motion.position = Vector2(137, 568)
	motion.relative = Vector2(27, -38)
	vp.push_input(motion, true)
	await process_frame
	check(action_log == [["attack_hold", true]], "move drag does not interrupt attack hold")
	var release := InputEventScreenTouch.new()
	release.index = 4
	release.position = hold.position
	release.pressed = false
	vp.push_input(release, true)
	var up := InputEventScreenTouch.new()
	up.index = 3
	up.position = motion.position
	up.pressed = false
	vp.push_input(up, true)
	await process_frame
	check(action_log == [["attack_hold", true], ["attack_hold", false]], "hold begins and releases once during movement")
	check(witness.touches.size() == 3, "movement press, drag, release reach gameplay witness")
	check(witness.touches.all(func(event: Dictionary) -> bool: return event.index == 3), "attack finger held by HUD only")
	var emu := InputEventMouseButton.new()
	emu.device = InputEvent.DEVICE_ID_EMULATION
	emu.button_index = MOUSE_BUTTON_LEFT
	emu.position = _actual_rect(b).get_center()
	emu.pressed = true
	vp.push_input(emu, true)
	var emu_release := InputEventMouseButton.new()
	emu_release.device = InputEvent.DEVICE_ID_EMULATION
	emu_release.button_index = MOUSE_BUTTON_LEFT
	emu_release.position = emu.position
	emu_release.pressed = false
	vp.push_input(emu_release, true)
	await process_frame
	check(action_log == [["attack_hold", true], ["attack_hold", false]], "synthetic mouse does not duplicate touch attack")
	action_log.clear()
	vp.push_input(hold, true)
	await process_frame
	release.canceled = true
	vp.push_input(release, true)
	await process_frame
	check(action_log == [["attack_hold", true], ["attack_hold", false]], "native touch cancellation releases attack")
	action_log.clear()
	vp.push_input(hold, true)
	await process_frame
	ui.show_pause()
	check(action_log == [["attack_hold", true], ["attack_hold", false]], "overlay cancels attack hold")
	ui.show_game()
	ui.update_hud(_sample("en"))
	action_log.clear()
	await _tap("camera")
	check(action_log == [["camera", null]], "gameplay perspective toggle emits null")
	action_log.clear()
	await _tap("pulse")
	check(action_log.is_empty(), "cooldown blocked from touch")
	action_log.clear()
	await _tap("interact")
	check(action_log == [["interact", null]], "contextual interact action")
	action_log.clear()
	await _tap("lamp")
	check(action_log == [["lamp", null]], "lamp toggle action")
	ui.update_hud({"lamp_available": false})
	check(_find_button("lamp") == null, "lamp hidden outside horror sectors")
	ui.show_shop(_items("en"), 28)
	action_log.clear()
	await _tap("buy", "armor", true)
	check(action_log == [["buy", "armor"]], "affordable buy action")
	action_log.clear()
	await _tap("buy", "meteor", true)
	check(action_log.is_empty(), "unaffordable upgrade blocked")
	await _tap("buy", "conductor", true)
	check(action_log.is_empty(), "max-level upgrade blocked even when affordable")
	await _tap("shop_next")
	check(ui._shop_page == 1 and is_instance_valid(_find_button("buy","battery",true)), "second workshop page touch")
	await _tap("shop_prev")
	check(ui._shop_page == 0 and is_instance_valid(_find_button("buy","armor",true)), "first workshop page touch")
	ui.show_chapter(2, "FIRST STAR", "The ceiling cracked.")
	action_log.clear()
	await _tap("chapter_begin", 2, true)
	check(action_log == [["chapter_begin", 2]], "chapter begin action")
	ui.show_ending("The signal awaits.")
	action_log.clear()
	await _tap("ending", "awaken", true)
	check(action_log == [["ending", "awaken"]], "ending decision awakens")
	ui.show_ending("The signal awaits.")
	action_log.clear()
	await _tap("ending", "wait", true)
	check(action_log == [["ending", "wait"]], "ending decision waits")
	ui.show_cinematic("An unknown signal.", 0.45, true)
	action_log.clear()
	await _tap("cinematic_skip")
	check(action_log == [["cinematic_skip", null]], "cinematic skip native touch")
	ui.show_notice("SECTOR CLEARED", "Three shards recovered.", "CONTINUE", "chapter_begin", 3)
	action_log.clear()
	await _tap("chapter_begin", 3, true)
	check(action_log == [["chapter_begin", 3]], "notice action forwards chapter")
	ui.set_touch_controls(false)
	ui.show_menu(false)
	await process_frame
	action_log.clear()
	await _mouse_click("new_game")
	check(action_log == [["new_game", null]], "desktop mouse button routed")

func _run() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.gui_disable_input = false
	vp.handle_input_locally = true
	root.add_child(vp)
	witness = InputWitness.new()
	vp.add_child(witness)
	ui = Hud.new()
	vp.add_child(ui)
	ui.action.connect(func(name: String, value: Variant): action_log.append([name, value]);_fixture_accept_preference(name,value))
	await process_frame
	for size: Vector2i in [Vector2i(720, 405), Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(2340, 1080)]:
		for lang: String in ["en", "ar"]:
			await _layout_cases(size, lang, true)
	for lang: String in ["en", "ar"]:
		await _layout_cases(Vector2i(1280, 720), lang, false)
	await _input_cases()
	var result := {"checks": checks, "failed": failures.size(), "failures": failures, "screen_states": diagnostics.size(), "states": diagnostics, "method": "Godot native headless Control layout/font metrics and actual SubViewport touch/mouse input; no pixel render/Android assertion"}
	print("UI_GATE_RESULT ", JSON.stringify(result))
	print("UI_GATE %d / %d passed; %d screen states" % [checks - failures.size(), checks, diagnostics.size()])
	quit(0 if failures.is_empty() else 1)

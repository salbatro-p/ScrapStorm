extends Node
const Hud = preload("res://ui/hud.gd")
var ui: CanvasLayer
var mobile := true
func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#415a60")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	ui=Hud.new()
	add_child(ui)
	ui.set_touch_controls(true)
	ui.action.connect(func(name: String, value: Variant): print("SCRAP_UI_QA_ACTION ", JSON.stringify({"name": name, "value": value})))
	ui.show_menu(false)
	print("SCRAP_UI_QA_BOOT")
func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:ui.show_menu(false)
		KEY_F2:ui.show_chapter(1, "الإرسال الأول" if ui.language=="ar" else "THE FIRST TRANSMISSION", "ثلاثة قرون من العزلة. مُسحت إحدى عشرة ذاكرة. يستيقظ صقر ويعثر على إرسال مجهول من أعماق السفينة." if ui.language=="ar" else "Three centuries beneath a sealed hull. Eleven memories have been purged. Saqr awakens to an unknown transmission deep inside the ship.")
		KEY_F3:
			ui.show_game()
			ui.update_hud({"hp":85,"max_hp":100,"energy":42,"max_energy":100,"scrap":124,"chapter":1,"chapter_title":"الإرسال الأول" if ui.language=="ar" else "First Transmission","objective":"استعد ثلاث شظايا من الممرات" if ui.language=="ar" else "Break the three marked roof supports","objective_done":2,"objective_total":3,"sector":"مدينة الحديد" if ui.language=="ar" else "Iron City","waypoint_label":"الشظية التالية" if ui.language=="ar" else "Next shard","waypoint_distance":33.4,"waypoint_bearing":0.5,"boss_hp":72,"boss_max_hp":100,"boss_name":"قفل الصدأ" if ui.language=="ar" else "THE RUST LOCK","prompt":"افتح بوابة القطاع" if ui.language=="ar" else "Open sector gate","status":"تمت استعادة الشرارة" if ui.language=="ar" else "SHARD RECOVERED","radio_speaker":"الصندوق الأسود" if ui.language=="ar" else "BLACK BOX","radio_line":"ظهرت إشارة غريبة من الأرشيف." if ui.language=="ar" else "An unknown signal has emerged from the archive.","cooldowns":{"pulse":{"remaining":2.4,"max":4.0}},"unlocks":{"meteor":true,"slow":true},"lore_count":3,"held_scrap":true,"lamp_available":true,"lamp_on":true,"target_name":"قفل الحراسة" if ui.language=="ar" else "Guard Lock","target_hp":38,"target_max_hp":100,"camera":"tpp","camera_transition":0.5})
			ui.set_touch_move(Vector2(0.6,-0.4))
		KEY_F4:
			ui.show_menu(false)
			ui.show_settings()
		KEY_F5:
			var items:Array=[]
			for i in range(9):
				var ids=["armor","conductor","shield","cannon","chronometer","meteor","battery","repair","collector"]
				var en=["Armor","Pulse conductor","Shield","Cannon","Chronometer","Meteor","Ion reservoir","Recovery weave","Salvage field"]
				var ar=["الهيكل","موصل النبضة","الدرع","المدفع","مقياس الزمن","النيزك","خزان الأيونات","نسيج الإصلاح","مجال الخردة"]
				items.append({"id":ids[i],"title":ar[i] if ui.language=="ar" else en[i],"description":"تطوير القدرة وقوة النجاة." if ui.language=="ar" else "Improve survival and recovered power.","cost":35 if i==6 else 15+i*30,"level":3 if i==1 else 1,"limit":3})
			ui.show_shop(items,124)
		KEY_B:
			if ui.screen=="shop":ui._dispatch("shop_next",null)
		KEY_F6:ui.show_challenge()
		KEY_F7:ui.show_ending("عشرة آلاف نائم ينتظرون قرارك. أطلق سراحهم أو أبق السفينة في الحجر حتى فك الإشارة." if ui.language=="ar" else "Beyond the ceiling a blue planet appears. Ten thousand sleeping people wait for your decision.")
		KEY_F8:ui.show_pause()
		KEY_F9:
			mobile=not mobile
			ui.set_touch_controls(mobile)
		KEY_F10:ui.set_language("ar" if ui.language=="en" else "en")
		KEY_F12:ui._dispatch("settings_display",null)
		KEY_C:ui.show_cinematic("إرسال مجهول يتحرك في أعماق السفينة. الذاكرة ممسوحة." if ui.language=="ar" else "An unknown transmission moves through the sealed ship. Memory purged.", 0.48, true)
		KEY_F11:
			ui.show_menu(true)
			ui._dispatch("new_game_confirm",null)
	var state_suffix := "-" + str(ui._settings_page) if ui.screen=="settings" else "-page%d" % (ui._shop_page+1) if ui.screen=="shop" else ""
	print("SCRAP_UI_QA_STATE ",ui.screen + state_suffix," ",ui.language," mobile=",mobile)

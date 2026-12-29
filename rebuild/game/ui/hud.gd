extends CanvasLayer
## Responsive, bilingual player-facing UI for ScrapStorm / The Last Spark.
## All passive controls ignore pointer input; only actionable controls capture touches.
signal action(name: String, value: Variant)

const BASE := Vector2(1280.0, 720.0)
const TouchLayout=preload("res://gameplay/touch_layout.gd")
const SafeArea = preload("res://ui/safe_area.gd")
const CampaignCatalog=preload("res://gameplay/campaign.gd")
const INK := Color("#071117")
const PANEL := Color("#102027")
const PANEL2 := Color("#152c32")
const EDGE := Color("#456665")
const BRIGHT := Color("#f4e9d6")
const MUTED := Color("#a9c0bb")
const AMBER := Color("#eab477")
const GOLD := Color("#ffd89a")
const TEAL := Color("#86dbcb")
const RED := Color("#ef947c")
const JOST := preload("res://assets/ui/fonts/Jost-Regular.ttf")
const JOST_BOLD := preload("res://assets/ui/fonts/Jost-Bold.ttf")
const ARABIC := preload("res://assets/ui/fonts/NotoSansArabic-Regular.ttf")
const ARABIC_BOLD := preload("res://assets/ui/fonts/NotoSansArabic-Bold.ttf")
const MARK := preload("res://assets/ui/mark.svg")
const FIELD := preload("res://assets/ui/menu_field.svg")
const FIELD_ART := preload("res://assets/ui/menu_field_art.svg")
const TITLE_ART_PATH := "res://assets/ui/title_art.jpg"

var language := "en"
var screen := "menu"
var difficulty := "normal"
var camera_mode := "fpp"
var graphics_mode := "balanced"
var sensitivity_mode := "normal"
var _expedition_active:=false
var _expedition_discoveries:=0
var _expedition_saved_scrap:=0
var touch_layout:=TouchLayout.RIGHT_AIM
var master_volume := 100
var sfx_volume:=100
var ambience_volume:=100
var cue_volume:=100
var haptics_enabled := true
var reduced_motion:=false
var anchor_assist:=false
var reticle_style:="standard"
var has_save := false
var touch_enabled := false
var _settings_origin := "menu"
var _settings_page := "general"
var _data: Dictionary = {}
var _shop_items: Array = []
var _shop_scrap := 0
var _shop_page := 0
var _archive_rows:Array=[]
var _expedition_unlocked:Array[int]=[]
var _expedition_stats:Dictionary={}
var _archive_filter:="story"
var _archive_page:=0
var _archive_page_size_last:=0
var _archive_selected:=0
var _chapter_number := 1
var _chapter_title := ""
var _chapter_body := ""
var _chapter_tip := ""
var _ending_body := ""
var _orison_synthesis_ready:=false
var _synthesis:Dictionary={}
var _synthesis_trace_index:=0
var _notice_title := ""
var _notice_body := ""
var _notice_caption := ""
var _notice_event := "menu"
var _notice_value: Variant = null
var _radio_page_key:=""
var _radio_pages:=PackedStringArray()
var _loading_sector:=-1
var _loading_built:=false
var _loading_warming:=false
var _cinematic_caption := ""
var _cinematic_title := ""
var _cinematic_progress := 0.0
var _cinematic_skippable := true
var _touch_move := Vector2.ZERO
var _frame: Control
var _virtual := BASE
var _scale := 1.0
var _buttons: Array[Button] = []
var _touches: Dictionary = {}
var _attack_touch_ids: Dictionary = {}
var _suppressed: Dictionary = {}
var _icon_cache: Dictionary = {}
var _hud: Dictionary = {}
var _abilities: Dictionary = {}
var _last_unlocks: Dictionary = {}
var _developer_page:=0
var _harbor_available:=false
var _last_lamp_available := false
var _focus_first: Button
var _viewport_size := Vector2.ZERO
var _safe_rect:=Rect2()
var _safe_poll:=0.0
var _menu_has_art := false
var _fallback_regular: FontVariation
var _fallback_bold: FontVariation
var _arabic_regular: FontVariation
var _arabic_bold: FontVariation
var _last_touch_msec := -10000
const DESKTOP_KEYS := {"attack": "LMB", "pulse": "Q", "power_next":"R","flight":"SPACE", "shield": "F", "slow": "T", "meteor": "G", "sprint": "SHIFT", "interact": "E", "lamp": "L", "thread": "H", "forge": "J","prism":"K","inertia":"K","foldframe":"K","counterpart":"K"}

## Simple vector ornament for the gameplay view. Never receives input.
class Reticle extends Control:
	var accent := Color("#f4e9d6")
	const BASE_TEXTURE=preload("res://assets/ui/performance/reticle.svg")
	var compact_render:=false
	var style:="standard"
	var hit_kind := ""
	var hit_time := 0.0
	var threats:Array[Dictionary]=[]
	var facing_yaw:=0.0
	const DURATIONS := {"guard":0.30,"hit":0.23,"break":0.42}
	const PRIORITIES := {"guard":1,"hit":2,"break":3}
	func confirm(kind: String) -> void:
		if not DURATIONS.has(kind): return
		if hit_time > 0.12 and int(PRIORITIES.get(hit_kind,0)) > int(PRIORITIES[kind]): return
		hit_kind = kind
		hit_time = float(DURATIONS[kind])
		set_process(true)
		queue_redraw()
	func register_incoming(world_bearing:float,yaw:float,shielded:bool) -> void:
		if not is_finite(world_bearing) or not is_finite(yaw):return
		facing_yaw=yaw
		for entry in threats:
			if absf(wrapf(world_bearing-float(entry.bearing),-PI,PI))<.35:
				entry.bearing=world_bearing;entry.shielded=shielded;entry.left=.82
				set_process(true);queue_redraw();return
		if threats.size()>=3:threats.pop_front()
		threats.append({"bearing":world_bearing,"shielded":shielded,"left":.82})
		set_process(true);queue_redraw()
	func set_facing(yaw:float)->void:
		if not is_finite(yaw):return
		var changed:=absf(wrapf(yaw-facing_yaw,-PI,PI))>.0001
		facing_yaw=yaw
		if changed and not threats.is_empty():queue_redraw()
	func relative_threat_angle(world_bearing:float)->float:
		return wrapf(facing_yaw-world_bearing,-PI,PI)
	func _ready() -> void:
		set_process(false)
	func _process(dt: float) -> void:
		hit_time = maxf(0.0, hit_time - dt)
		if hit_time <= 0.0:hit_kind = ""
		for i in range(threats.size()-1,-1,-1):
			threats[i].left=maxf(0.0,float(threats[i].left)-dt)
			if threats[i].left<=0.0:threats.remove_at(i)
		if hit_time<=0.0 and threats.is_empty():set_process(false)
		queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		if style=="focus":
			# Stable high-contrast center reference, still shows damage/impact cues.
			draw_circle(c,4.4,Color(0.015,0.025,0.03,0.96),true,-1,true)
			draw_circle(c,2.5,Color.WHITE,true,-1,true)
		elif style=="contrast":
			draw_circle(c,3.5,Color.BLACK,true,-1,true)
			draw_circle(c,1.8,Color.WHITE,true,-1,true)
			for direction:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				draw_line(c+direction*6.0,c+direction*15.0,Color.BLACK,5.0,true)
				draw_line(c+direction*7.0,c+direction*14.0,Color.WHITE,2.2,true)
		elif compact_render:
			draw_texture_rect(BASE_TEXTURE,Rect2(Vector2.ZERO,size),false)
		else:
			var col := accent
			col.a = 0.83
			draw_circle(c, 1.7, col)
			for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + direction * 5.5, c + direction * 11.5, Color(0.02, 0.05, 0.06, 0.78), 3.4, true)
				draw_line(c + direction * 6.0, c + direction * 11.0, col, 1.4, true)
		# Compact arc just beyond reticle, inside the 27-unit target-label gap.
		# Bearing is world-anchored and updates as the player turns.
		for entry in threats:
			var bearing:=relative_threat_angle(float(entry.bearing))-PI*.5
			var fade_in:=clampf(float(entry.left)/.28,0.0,1.0)
			var tint_in:=Color("#82eaff") if bool(entry.shielded) else Color("#ff7775")
			tint_in.a=fade_in
			var spread:=.33
			draw_arc(c,23.0,bearing-spread,bearing+spread,12,Color(0.05,0.02,0.04,fade_in),5.0,true)
			draw_arc(c,23.0,bearing-spread,bearing+spread,12,tint_in,2.7,true)
			if not bool(entry.shielded):
				var d:=Vector2(cos(bearing),sin(bearing))
				draw_line(c+d*21.5,c+d*25.0,tint_in,2.5,true)
		if hit_time <= 0.0: return
		var fade := clampf(hit_time / 0.12, 0.0, 1.0)
		var tint := Color("#ffd18e") if hit_kind == "guard" else (Color("#85f5d9") if hit_kind == "break" else Color("#fff6e4"))
		tint.a = fade
		for raw: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var d := raw.normalized()
			var outer := c + d * (17.0 if hit_kind == "break" else 15.0)
			var inner := c + d * (7.0 if hit_kind == "hit" else 10.0)
			if hit_kind == "guard":
				# A shield-shaped bracket, not the confirmed-hit X.
				var ortho := d.orthogonal()
				draw_line(outer - ortho * 3.0, outer + ortho * 3.0, Color(0.02,0.05,0.06,fade), 5.0, true)
				draw_line(outer - ortho * 3.0, outer + ortho * 3.0, tint, 2.0, true)
			else:
				draw_line(inner, outer, Color(0.02,0.05,0.06,fade), 4.8, true)
				draw_line(inner, outer, tint, 2.0, true)
				if hit_kind == "break":
					var end := outer - d * 2.0
					draw_line(end + d.orthogonal()*2.8, end - d.orthogonal()*2.8, tint, 1.6, true)

## Cooldown/status dial placed behind the text caption, but above the button face.
class CooldownDial extends Control:
	# Static, oversampled ready stroke for the three authored HUD dial sizes.
	# This is purely presentation: input, cooldown timing and ready state are
	# untouched, and arbitrary future sizes fall back to the original vector.
	const READY_44=preload("res://assets/ui/performance/cooldown_ready_44.svg")
	const READY_65=preload("res://assets/ui/performance/cooldown_ready_65.svg")
	const READY_85=preload("res://assets/ui/performance/cooldown_ready_85.svg")
	var compact_render:=false
	var amount := 0.0
	var ready_color := Color("#eab477")
	func set_amount(value: float) -> void:
		var normalized:=clampf(value,0.0,1.0)
		if not is_equal_approx(normalized, amount):
			amount = normalized
			queue_redraw()
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 7.5
		var c := size * 0.5
		var muted := ready_color
		muted.a = 0.20
		# When fully ready, the active stroke covers the muted track. One
		# composited stroke is visually equivalent without another submission.
		var ready:=compact_render and amount<=0.0001
		var active := ready_color
		active.a = 0.92 if ready else 0.90
		if ready and absf(size.x-size.y)<.01:
			var texture:Texture2D=null
			if absf(size.x-44.0)<.01:texture=READY_44
			elif absf(size.x-65.0)<.01:texture=READY_65
			elif absf(size.x-85.0)<.01:texture=READY_85
			if texture!=null:
				draw_texture_rect(texture,Rect2(Vector2.ZERO,size),false,active)
				return
		var points:=32 if compact_render else 64
		if not ready:draw_arc(c, r, -PI * 0.65, PI * 1.18, points, muted, 2.0, true)
		draw_arc(c, r, -PI * 0.65, -PI * 0.65 + TAU * (1.0 - amount) * 0.92, points, active, 2.0, true)

## Separate immutable arrow geometry from the static compass track.
## Rotating the arrow changes a CanvasItem transform, not its draw cache.
class NavigationArrow extends Polygon2D:
	func _ready()->void:
		polygon=PackedVector2Array([Vector2(0,-12),Vector2(7,1),Vector2(3,1),Vector2(3,9),Vector2(-3,9),Vector2(-3,1),Vector2(-7,1)])
		color=Color("#86dbcb")
	func set_tint(value:Color)->void:
		if color!=value:color=value

class NavigationCue extends Control:
	var bearing := 0.0
	var aligned := true
	var arrow:NavigationArrow
	func _ready()->void:
		arrow=NavigationArrow.new();add_child(arrow)
		resized.connect(_resize_arrow);_resize_arrow()
		arrow.set_tint(Color("#86dbcb") if aligned else Color("#eab477"))
	func _resize_arrow()->void:
		if is_instance_valid(arrow):
			arrow.position=size*.5;arrow.rotation=bearing
	func update_bearing(angle: float) -> void:
		if not is_finite(angle):return
		var next := wrapf(angle, -PI, PI)
		if absf(wrapf(next-bearing,-PI,PI)) > 0.005:
			bearing = next
			aligned = absf(next) < 0.35
			if is_instance_valid(arrow):
				arrow.rotation=bearing
				arrow.set_tint(Color("#86dbcb") if aligned else Color("#eab477"))
	func _draw() -> void:
		var c := size * 0.5
		var radius:=minf(size.x,size.y)*.5-3.0
		var ink:=Color(.45,.68,.64,.65)
		for x in [-1.0,1.0]:
			for y in [-1.0,1.0]:
				var a:=c+Vector2(x*radius,y*radius)
				draw_polyline(PackedVector2Array([a+Vector2(-x*6,0),a,a+Vector2(0,-y*6)]),ink,1.6,true)
		for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:draw_line(c+d*(radius-4.),c+d*radius,ink,1.25,true)

class MoveGuide extends Control:
	const BASE_TEXTURE=preload("res://assets/ui/performance/move_base.svg")
	const KNOB_TEXTURE=preload("res://assets/ui/performance/move_knob.svg")
	var compact_render:=false
	var travel := Vector2.ZERO
	func set_move(value: Vector2) -> void:
		var next := value.limit_length(1.0)
		if travel.distance_squared_to(next) > 0.0001:
			travel = next
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) / 2.0 - 6.0
		if compact_render:
			# Oversampled authored SVG preserves the original geometry. Draw
			# the fixed guide and movable knob as two reusable textured quads.
			draw_texture_rect(BASE_TEXTURE,Rect2(Vector2.ZERO,size),false)
			var knob_position:=c+travel*r*.60
			var knob_size:=Vector2.ONE*(r/80.0)*42.0
			draw_texture_rect(KNOB_TEXTURE,Rect2(knob_position-knob_size*.5,knob_size),false)
			return
		draw_circle(c, r, Color(0.05, 0.10, 0.12, 0.17))
		draw_arc(c, r, 0, TAU, 56, Color(0.58, 0.77, 0.73, 0.34), 2.0, true)
		draw_arc(c, r * 0.45, 0, TAU, 40, Color(0.58, 0.77, 0.73, 0.22), 1.4, true)
		var knob := c + travel * r * 0.60
		draw_circle(knob, r * 0.23, Color(0.16, 0.37, 0.36, 0.57))
		draw_arc(knob, r * 0.23, 0, TAU, 36, Color(0.67, 0.90, 0.84, 0.75), 1.8, true)
		draw_circle(knob, r * 0.075, Color(0.67, 0.90, 0.84, 0.75))
		for v: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var side := Vector2(-v.y, v.x)
			var tip := c + v * (r - 12.0)
			draw_line(tip, tip - v * 8.0 + side * 6.0, Color(0.70, 0.90, 0.85, 0.46), 2.0, true)
			draw_line(tip, tip - v * 8.0 - side * 6.0, Color(0.70, 0.90, 0.85, 0.46), 2.0, true)

func _ready() -> void:
	layer = 20
	_fallback_regular = _typeface(JOST, ARABIC)
	_fallback_bold = _typeface(JOST_BOLD, ARABIC_BOLD)
	_arabic_regular = _typeface(ARABIC, JOST)
	_arabic_bold = _typeface(ARABIC_BOLD, JOST_BOLD)
	touch_enabled = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	_frame = Control.new()
	_frame.name = "ScrapInterface"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	get_viewport().size_changed.connect(_on_viewport_size)
	_rebuild()

func tr_ui(en: String, ar: String) -> String:
	return ar if language == "ar" else en

func _typeface(primary: Font, fallback: Font) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = primary
	f.fallbacks = [fallback]
	return f

func _font(bold := false, force_ltr := false) -> Font:
	if language == "ar" and not force_ltr:
		return _arabic_bold if bold else _arabic_regular
	return _fallback_bold if bold else _fallback_regular

func _covers(font: Font, text: String) -> bool:
	for i: int in range(text.length()):
		var codepoint := text.unicode_at(i)
		if codepoint > 32 and not font.has_char(codepoint):
			return false
	return true

func _text_font(text: String, bold: bool, force_ltr := false) -> Font:
	var latin := JOST_BOLD if bold else JOST
	var arabic := ARABIC_BOLD if bold else ARABIC
	# Prefer one actual face for glyphs it covers. Including the Arabic fallback
	# in purely Latin text artificially increases every line's ascent/descent.
	if _covers(latin, text) and (language == "en" or force_ltr or not _covers(arabic, text)):
		return latin
	if _covers(arabic, text):
		return arabic
	return _font(bold, force_ltr)

func _on_viewport_size() -> void:
	if get_viewport().get_visible_rect().size.distance_to(_viewport_size) > 0.5:
		_rebuild()

func _place(c: Control, rect: Rect2) -> void:
	# RTL resize can adjust X to preserve the trailing edge: set size before position.
	c.size = rect.size
	c.position = rect.position

func _r(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x, y, w, h)

func _touch_rect(x:float,y:float,w:float,h:float)->Rect2:
	return TouchLayout.control_rect(Rect2(x,y,w,h),_virtual.x,touch_layout)

func _lead(x: float, y: float, w: float, h: float) -> Rect2:
	return _r(_virtual.x - x - w if language == "ar" else x, y, w, h)

func _color_rect(rect: Rect2, col: Color, parent: Control = null) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _frame).add_child(c)
	_place(c, rect)
	return c

func _box_style(bg: Color, border: Color, radius := 8, thickness := 1, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(thickness)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.anti_aliasing = true
	return s

func _panel(rect: Rect2, bg := Color(0.045, 0.085, 0.11, 0.90), border := Color(0.35, 0.54, 0.52, 0.55), radius := 8, parent: Control = null) -> Panel:
	var c := Panel.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if screen=="game":
		# An industrial telemetry surface: solid glass only where text needs it,
		# an open upper/lower rail instead of a rounded floating spell card.
		var graphite:=Color(.024,.035,.044,clampf(bg.a*.94,.72,.89))
		if bg.r>bg.b+.015:graphite=Color(.062,.032,.032,clampf(bg.a,.78,.94))
		var rail:=Color(border.r,border.g,border.b,minf(.75,border.a*1.12))
		var plate:=_box_style(graphite,rail,3,1)
		plate.border_width_left=0;plate.border_width_right=0
		c.add_theme_stylebox_override("panel",plate)
	elif screen=="settings":
		# Flat, readable control groups with a single structural divider.
		var row_surface:=_box_style(Color(.035,.046,.055,.91),Color(.31,.39,.39,.5),0,0)
		row_surface.border_width_bottom=1
		c.add_theme_stylebox_override("panel",row_surface)
	else:c.add_theme_stylebox_override("panel", _box_style(bg, border, radius, 1))
	(parent if parent != null else _frame).add_child(c)
	_place(c, rect)
	return c

func _label(rect: Rect2, txt: String, point_size := 22, col := BRIGHT, bold := false, align := -1, parent: Control = null, wrap := false, force_ltr := false) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _text_font(txt, bold, force_ltr))
	l.add_theme_font_size_override("font_size", point_size)
	l.add_theme_color_override("font_color", col)
	var compact:=screen=="game" and graphics_mode=="performance"
	# All gameplay text is on dark high-contrast backplates; omit the barely
	# visible extra glyph-shadow draw in the mobile-focused profile only.
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT if compact else Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0 if compact else 1)
	l.horizontal_alignment = (HORIZONTAL_ALIGNMENT_RIGHT if language == "ar" and not force_ltr else HORIZONTAL_ALIGNMENT_LEFT) if align < 0 else align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_direction = Control.TEXT_DIRECTION_LTR if force_ltr or language == "en" else Control.TEXT_DIRECTION_RTL
	# Geometry and alignment are explicitly mirrored by _lead / row layouts.
	# Keep label layout LTR so a requested RIGHT alignment is not flipped
	# again by Godot; text_direction still performs genuine RTL shaping.
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	# Give the label its real width before assigning wrapped text. Setting the
	# text while the control is zero-width creates a giant wrapped min height
	# in Godot (blank text in WebGL even though line-count checks pass).
	l.clip_text = true
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", 0)
	(parent if parent != null else _frame).add_child(l)
	_place(l, rect)
	l.set_meta("preferred_font_size", point_size)
	l.set_meta("layout_rect", rect)
	l.set_meta("font_bold", bold)
	l.set_meta("forced_ltr", force_ltr)
	_fit_label(l, txt)
	return l

func _fit_label(l: Label, txt: String) -> void:
	# Fit content within its authored rectangle, with actual shaped font metrics.
	# Body text wraps; single-line data stays readable and only fits horizontally.
	var rect: Rect2 = l.get_meta("layout_rect")
	var preferred := int(l.get_meta("preferred_font_size"))
	var f := _text_font(txt, bool(l.get_meta("font_bold")), bool(l.get_meta("forced_ltr")))
	if l.get_theme_font("font") != f:
		l.add_theme_font_override("font", f)
	var measured := Vector2.ZERO
	var px := preferred
	var wraps := l.autowrap_mode != TextServer.AUTOWRAP_OFF
	var min_px := mini(preferred, 14)
	while px > min_px:
		if wraps:
			measured = f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, px)
			if measured.x <= rect.size.x + 0.5 and measured.y <= rect.size.y - 3.0:
				break
		else:
			measured = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px)
			if measured.x <= rect.size.x + 0.5:
				break
		px -= 1
	if l.get_theme_font_size("font_size") != px:
		l.add_theme_font_size_override("font_size", px)
	l.text = txt
	_place(l, rect)

func _texture(rect: Rect2, tex: Texture2D, tint := Color.WHITE, parent: Control = null, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var c := TextureRect.new()
	c.texture = tex
	c.modulate = tint
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = stretch
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _frame).add_child(c)
	_place(c, rect)
	return c

func _icon(name: String) -> Texture2D:
	if not _icon_cache.has(name):
		var path := "res://assets/ui/icons/%s.svg" % name
		if ResourceLoader.exists(path):
			_icon_cache[name] = load(path)
		else:
			_icon_cache[name] = null
	return _icon_cache[name]

func _button(rect: Rect2, title: String, event_name: String, value: Variant = null, icon_name := "", accent := AMBER, primary := false, enabled := true, centered := false, font_size := 24, radius := 7, parent: Control = null) -> Button:
	var b := Button.new()
	b.name = "Action_" + event_name + ("_" + str(value) if value != null else "")
	b.text = title
	b.tooltip_text = title
	b.accessibility_name = title if not title.is_empty() else event_name
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE if screen == "game" else Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text_direction = Control.TEXT_DIRECTION_RTL if language == "ar" else Control.TEXT_DIRECTION_LTR
	b.layout_direction = Control.LAYOUT_DIRECTION_RTL if language == "ar" else Control.LAYOUT_DIRECTION_LTR
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 27)
	b.add_theme_constant_override("h_separation", 14)
	b.add_theme_font_override("font", _text_font(title, true))
	b.add_theme_font_size_override("font_size", font_size)
	if icon_name != "":
		b.icon = _icon(icon_name)
	var base_bg := Color(0.045,0.065,0.077,.84) if screen=="game" else Color(0.047,0.074,0.089,.94)
	if screen=="game":radius=mini(radius,6)
	elif screen=="menu":radius=mini(radius,6)
	var fg := BRIGHT
	var tinted := Color(accent.r, accent.g, accent.b, 0.82)
	if primary:
		base_bg = Color(accent.r, accent.g, accent.b, 0.96)
		fg = INK
	var hover_bg := base_bg.lerp(accent, 0.16 if not primary else 0.22)
	var pressed_bg := base_bg.lerp(accent, 0.26 if not primary else 0.35)
	b.add_theme_stylebox_override("normal", _box_style(base_bg, tinted, radius, 1, 20))
	b.add_theme_stylebox_override("hover", _box_style(hover_bg.lightened(0.025), GOLD if primary else accent, radius, 2, 19))
	b.add_theme_stylebox_override("pressed", _box_style(pressed_bg, accent.lightened(0.18), radius, 2, 19))
	b.add_theme_stylebox_override("disabled", _box_style(Color(0.06, 0.11, 0.13, 0.88), Color(0.30, 0.42, 0.43, 0.66), radius, 1, 20))
	var focus_style := _box_style(Color(0, 0, 0, 0), TEAL, radius, 3, 18)
	focus_style.draw_center = false
	b.add_theme_stylebox_override("focus", focus_style)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.add_theme_color_override("icon_disabled_color", MUTED)
	(parent if parent != null else _frame).add_child(b)
	_place(b, rect)
	b.set_meta("action_name", event_name)
	b.set_meta("action_value", value)
	_buttons.append(b)
	b.pressed.connect(_on_button_pressed.bind(b))
	if enabled and screen != "game" and not is_instance_valid(_focus_first):
		_focus_first = b
	return b

func _on_button_pressed(b: Button) -> void:
	if not is_instance_valid(b):
		return
	if int(_suppressed.get(b.get_instance_id(), -99999)) + 420 > Time.get_ticks_msec():
		return
	_trigger_button(b)

func _trigger_button(b: Button) -> void:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():
		return
	var event_name := String(b.get_meta("action_name"))
	var event_value: Variant = b.get_meta("action_value") if b.has_meta("action_value") else null
	_dispatch(event_name, event_value)

func _dispatch(event_name: String, event_value: Variant) -> void:
	# Preferences are requests, not optimistic visual mutations. The Main
	# controller commits them and returns the accepted display model.
	if event_name in CampaignCatalog.SETTING_NAMES:
		action.emit(event_name,event_value)
		return
	match event_name:
		"settings_audio":
			_settings_page="audio"
			_rebuild()
			return
		"settings_comfort":
			_settings_page="comfort"
			_rebuild()
			return
		"settings_general":
			_settings_page = "general"
			_rebuild()
			return
		"settings_display":
			_settings_page = "display"
			_rebuild()
			return
		"developer_menu":
			screen="developer_stages";_developer_page=0;_rebuild();return
		"developer_page":
			_developer_page=clampi(int(event_value),0,2);_rebuild();return
		"challenge_menu":
			screen = "challenge"
			_rebuild()
			return
		"new_game_confirm":
			if has_save:
				screen = "new_confirm"
				_rebuild()
				return
			event_name = "new_game"
		"menu_cancel":
			show_menu(has_save)
			return
		"settings_back":
			if _settings_origin == "pause":
				show_pause()
			else:
				show_menu(has_save)
		"archive_filter":
			if str(event_value) in ["story","echo","relic","decision"]:
				_archive_filter=str(event_value);_archive_page=0;_archive_selected=0;_rebuild()
			return
		"archive_entry":
			_archive_selected=int(event_value);_rebuild();return
		"archive_next":
			_archive_page+=1;_archive_selected=_archive_page*_archive_page_size();_rebuild();return
		"archive_prev":
			_archive_page=maxi(0,_archive_page-1);_archive_selected=_archive_page*_archive_page_size();_rebuild();return
		"shop_next":
			_shop_page += 1
			_rebuild()
			return
		"shop_prev":
			_shop_page = maxi(0, _shop_page - 1)
			_rebuild()
			return
	action.emit(event_name, event_value)

func _button_at(pos: Vector2) -> Button:
	for i: int in range(_buttons.size() - 1, -1, -1):
		var b := _buttons[i]
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue
		var local_pos := b.get_global_transform_with_canvas().affine_inverse() * pos
		if Rect2(Vector2.ZERO, b.size).has_point(local_pos):
			return b
	return null

func owns_pointer(pos: Vector2) -> bool:
	## Pass a viewport-space position from the player's touch/mouse press.
	return screen != "game" or _button_at(pos) != null or (touch_enabled and not _safe_rect.has_point(pos))

func is_gameplay_active() -> bool:
	return screen == "game"

func _start_attack_hold(index: int) -> void:
	if _attack_touch_ids.has(index):
		return
	var first := _attack_touch_ids.is_empty()
	_attack_touch_ids[index] = true
	if first:
		# Root starts a strike immediately and repeats on its real cooldown.
		# Do not also emit attack for native touch; desktop mouse remains separate.
		action.emit("attack_hold", true)

func _release_attack_hold(index: int) -> void:
	if not _attack_touch_ids.has(index):
		return
	_attack_touch_ids.erase(index)
	if _attack_touch_ids.is_empty():
		action.emit("attack_hold", false)

func _cancel_attack_holds() -> void:
	if not _attack_touch_ids.is_empty():
		_attack_touch_ids.clear()
		action.emit("attack_hold", false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_attack_holds()
		_touches.clear()

func _input(event: InputEvent) -> void:
	# Native touch dispatch allows look/move and skill presses on different fingers.
	# Godot's synthetic mouse press is suppressed for that button to avoid duplicate actions.
	if event is InputEventScreenTouch:
		_last_touch_msec = Time.get_ticks_msec()
		if event.pressed and not event.canceled:
			var hit := _button_at(event.position)
			if is_instance_valid(hit):
				var holding_attack := screen == "game" and str(hit.get_meta("action_name")) == "attack" and not bool(_data.get("foldframe_compact",false)) and not bool(_data.get("foldframe_transition",false))
				_touches[event.index] = {"button": hit, "dispatched": screen == "game", "attack_hold": holding_attack}
				_suppressed[hit.get_instance_id()] = Time.get_ticks_msec()
				get_viewport().set_input_as_handled()
				if holding_attack:
					_start_attack_hold(event.index)
				elif screen == "game":
					_trigger_button(hit)
			elif screen != "game":
				get_viewport().set_input_as_handled()
		elif _touches.has(event.index):
			var detail: Dictionary = _touches[event.index]
			_touches.erase(event.index)
			var b: Button = detail.get("button")
			get_viewport().set_input_as_handled()
			if bool(detail.get("attack_hold", false)):
				_release_attack_hold(event.index)
			if is_instance_valid(b):
				_suppressed[b.get_instance_id()] = Time.get_ticks_msec()
				if not event.canceled and not bool(detail.get("dispatched", false)) and b == _button_at(event.position):
					_trigger_button(b)
		elif screen != "game":
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_last_touch_msec = Time.get_ticks_msec()
		if _touches.has(event.index) or screen != "game":
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec() - _last_touch_msec < 500:
		# The native touch path above already dispatched, so consume the companion event.
		get_viewport().set_input_as_handled()

func _clear() -> void:
	_cancel_attack_holds()
	_buttons.clear()
	_hud.clear()
	_abilities.clear()
	_touches.clear()
	_suppressed.clear()
	_focus_first = null
	if not is_instance_valid(_frame):
		return
	for c: Node in _frame.get_children():
		_frame.remove_child(c)
		c.queue_free()

func _safe_viewport_rect(full: Vector2) -> Rect2:
	if not OS.has_feature("android") and not OS.has_feature("ios"):
		return Rect2(Vector2.ZERO, full)
	if not get_viewport() is Window:
		return Rect2(Vector2.ZERO, full)
	return SafeArea.project_rect(full, Vector2(DisplayServer.window_get_size()), DisplayServer.get_display_safe_area(), OS.has_feature("android"))

func _process(dt: float) -> void:
	# The navigation bar may appear without a viewport resize. Reflow only if
	# physical insets genuinely change; avoid repeatedly rebuilding controls.
	if not OS.has_feature("android") and not OS.has_feature("ios"):
		return
	_safe_poll -= dt
	if _safe_poll > 0:
		return
	_safe_poll = 0.5
	var next := _safe_viewport_rect(get_viewport().get_visible_rect().size)
	if not next.position.is_equal_approx(_safe_rect.position) or not next.size.is_equal_approx(_safe_rect.size):
		_rebuild()

func _bleed_rect() -> Rect2:
	return Rect2(-_frame.position / _scale, _viewport_size / _scale)

func _rebuild() -> void:
	if not is_instance_valid(_frame):
		return
	_clear()
	_viewport_size = get_viewport().get_visible_rect().size
	var safe := _safe_viewport_rect(_viewport_size)
	_safe_rect = safe
	_scale = maxf(0.1, minf(safe.size.x / BASE.x, safe.size.y / BASE.y))
	_virtual = safe.size / _scale
	_frame.scale = Vector2.ONE * _scale
	_frame.size = _virtual
	_frame.position = safe.position
	match screen:
		"game":
			_build_game()
			_refresh_hud()
		"menu":
			_build_menu()
		"pause":
			_build_pause()
		"settings":
			_build_settings()
		"shop":
			_build_shop()
		"archive":
			_build_archive()
		"chapter":
			_build_chapter()
		"ending":
			_build_ending()
		"episode":
			_build_episode_offer()
		"archive_choice":
			_build_archive_choice()
		"archive_review":
			_build_archive_review()
		"harbor_choice":
			_build_harbor_choice()
		"harbor_review":
			_build_harbor_review()
		"meridian_choice":
			_build_meridian_choice()
		"meridian_review":
			_build_meridian_review()
		"cinder_choice":
			_build_cinder_choice()
		"cinder_review":
			_build_cinder_review()
		"foundry_choice":
			_build_foundry_choice()
		"foundry_review":
			_build_foundry_review()
		"orison_choice":
			_build_orison_choice()
		"orison_review":
			_build_orison_review()
		"synthesis":
			_build_synthesis()
		"synthesis_trace":
			_build_synthesis_trace()
		"developer_stages":
			_build_developer_stages()
		"challenge":
			_build_challenge()
		"expeditions":
			_build_expeditions()
		"new_confirm":
			_build_new_confirm()
		"exit_confirm":
			_build_exit_confirm()
		"loading":
			_build_loading()
		"notice":
			_build_notice()
		"cinematic":
			_build_cinematic()
			_refresh_cinematic()
	if is_instance_valid(_focus_first) and _focus_first.is_visible_in_tree() and not touch_enabled and screen != "game":
		_focus_first.grab_focus()

func show_loading(sector:int=-1) -> void:
	_loading_sector=sector if sector>=0 and sector<CampaignCatalog.SECTORS.size() else -1
	_loading_built=false;_loading_warming=false
	screen="loading"
	_rebuild()

## Mark only real CPU completion. The next rendered frame is still pending;
## no fake percentage, countdown or claim that the GPU has finished.
func mark_loading_built()->void:
	if screen!="loading" or _loading_built:return
	_loading_built=true
	_refresh_loading()

func mark_loading_warming()->void:
	if screen!="loading" or not _loading_built or _loading_warming:return
	_loading_warming=true
	_refresh_loading()

func show_menu(save_available: bool) -> void:
	has_save = save_available
	screen = "menu"
	_rebuild()

func show_exit_confirm() -> void:
	screen = "exit_confirm"
	_rebuild()

## Combat feedback is based on actual damage, never a raycast alone.
func confirm_damage(kind:String) -> void:
	if screen != "game": return
	var cross:Variant = _hud.get("crosshair")
	if is_instance_valid(cross): cross.confirm(kind)

func confirm_incoming(world_bearing:float, yaw:float, shielded:bool) -> void:
	if screen != "game":return
	var cross:Variant = _hud.get("crosshair")
	if is_instance_valid(cross):cross.register_incoming(world_bearing,yaw,shielded)

## Only direction-dependent presentation follows the render frame. The
## expensive HUD refresh (labels, raycasts, progress and controls) stays at
## its existing cadence. No threat information is created by this method.
func update_directional_feedback(yaw:float,waypoint_bearing:float=NAN)->void:
	if screen!="game":return
	if is_finite(yaw):
		_data["camera_yaw"]=yaw
		var cross:Variant=_hud.get("crosshair")
		if is_instance_valid(cross):cross.set_facing(yaw)
	if is_finite(waypoint_bearing):
		_data["waypoint_bearing"]=waypoint_bearing
		var nav:Variant=_hud.get("nav")
		if is_instance_valid(nav) and nav.visible:nav.update_bearing(waypoint_bearing)

func show_game() -> void:
	if screen == "game" and is_instance_valid(_frame) and not _hud.is_empty():
		_refresh_hud()
		return
	screen = "game"
	_rebuild()

func show_pause() -> void:
	screen = "pause"
	_rebuild()

func show_settings() -> void:
	if screen != "settings":
		_settings_origin = "pause" if screen == "pause" or screen == "game" else "menu"
		_settings_page = "general"
	screen = "settings"
	_rebuild()

func restore_settings_view(origin:String,page:String)->void:
	_settings_origin=origin
	_settings_page=page
	screen="settings"
	_rebuild()

func show_archive(rows:Array)->void:
	_archive_rows=rows.duplicate(true)
	_archive_filter="story";_archive_page=0;_archive_selected=0;_archive_page_size_last=0
	screen="archive";_rebuild()

## Informational counters only: the authoritative reward is the separately
## verified campaign checkpoint. No UI data writes campaign currency.
func set_expedition_context(active:bool,discoveries:int=0,saved_scrap:int=0)->void:
	var changed:=_expedition_active!=active
	_expedition_active=active
	_expedition_discoveries=maxi(0,discoveries) if active else 0
	_expedition_saved_scrap=maxi(0,saved_scrap) if active else 0
	if changed and screen=="game":_rebuild()

func show_shop(items: Array, scrap: int) -> void:
	var was_shop := screen == "shop"
	_shop_items = items.duplicate(true)
	_shop_scrap = maxi(0, scrap)
	if not was_shop:
		_shop_page = 0
	_shop_page = clampi(_shop_page, 0, maxi(0, ceili(float(_shop_items.size()) / 6.0) - 1))
	screen = "shop"
	_rebuild()

func show_chapter(number: int, title: String, body: String, tip: String = "") -> void:
	_chapter_number = number
	_chapter_title = title
	_chapter_body = body
	_chapter_tip = tip
	screen = "chapter"
	_rebuild()

func show_ending(body: String) -> void:
	_ending_body = body
	screen = "ending"
	_rebuild()

func show_episode_offer(body:String) -> void:
	_ending_body=body
	screen="episode"
	_rebuild()

func show_archive_review(body:String,harbor_available:=false) -> void:
	_harbor_available=harbor_available
	_ending_body=body
	screen="archive_review"
	_rebuild()

func show_harbor_choice(body:String)->void:
	_ending_body=body;screen="harbor_choice";_rebuild()

func show_harbor_review(body:String)->void:
	_ending_body=body;screen="harbor_review";_rebuild()

func show_meridian_choice(body:String)->void:
	_ending_body=body;screen="meridian_choice";_rebuild()

func show_expeditions(unlocked:Array[int],stats:Dictionary={})->void:
	_expedition_unlocked.assign(unlocked)
	_expedition_stats=stats.duplicate(true)
	screen="expeditions";_rebuild()

func show_meridian_review(body:String)->void:
	_ending_body=body;screen="meridian_review";_rebuild()

func show_cinder_choice(body:String)->void:
	_ending_body=body;screen="cinder_choice";_rebuild()
func show_cinder_review(body:String)->void:
	_ending_body=body;screen="cinder_review";_rebuild()

func show_foundry_choice(body:String)->void:
	_ending_body=body;screen="foundry_choice";_rebuild()
func show_orison_choice(body:String)->void:
	_ending_body=body;screen="orison_choice";_rebuild()
func show_orison_review(body:String,synthesis_ready:bool=false)->void:
	_ending_body=body;_orison_synthesis_ready=synthesis_ready;screen="orison_review";_rebuild()
func show_synthesis(data:Dictionary)->void:
	_synthesis=data.duplicate(true);screen="synthesis";_rebuild()
func show_synthesis_trace()->void:
	var traces:Array=_synthesis.get("traces",[])
	if traces.is_empty():return
	_synthesis_trace_index=0;screen="synthesis_trace";_rebuild()
func advance_synthesis_trace(step:int)->void:
	if screen!="synthesis_trace" or step not in [-1,1]:return
	var rows:Array=_synthesis.get("traces",[])
	if rows.is_empty():return
	var next:=clampi(_synthesis_trace_index+step,0,rows.size()-1)
	if next!=_synthesis_trace_index:_synthesis_trace_index=next;_rebuild()
func return_synthesis()->void:
	if screen=="synthesis_trace":screen="synthesis";_rebuild()
func show_foundry_review(body:String)->void:
	_ending_body=body;screen="foundry_review";_rebuild()

func show_archive_choice(body:String) -> void:
	_ending_body=body
	screen="archive_choice"
	_rebuild()

func show_cinematic(caption: String, progress: float, skippable := true, arrival_title := "") -> void:
	## A slim overlay on the actual moving 3D camera, never a fake background.
	_cinematic_caption = caption
	_cinematic_title = arrival_title
	_cinematic_progress = clampf(progress, 0.0, 1.0)
	_cinematic_skippable = skippable
	if screen != "cinematic" or not _hud.has("cinematic_progress"):
		screen = "cinematic"
		_rebuild()
		return
	_refresh_cinematic()

func show_notice(title: String, body: String, button_caption: String, event_name: String, value: Variant = null) -> void:
	_notice_title = title
	_notice_body = body
	_notice_caption = button_caption
	_notice_event = event_name
	_notice_value = value
	screen = "notice"
	_rebuild()

func show_challenge() -> void:
	screen = "challenge"
	_rebuild()

func set_touch_move(vec: Vector2) -> void:
	## Vector in screen orientation: +X right, +Y down. Root retains authority over movement.
	_touch_move = vec.limit_length(1.0)
	if screen == "game" and _hud.has("move_guide"):
		var guide: MoveGuide = _hud["move_guide"]
		guide.set_move(_touch_move)

func set_language(code: String) -> void:
	var new_lang := "ar" if code.to_lower().begins_with("ar") else "en"
	if new_lang != language:
		language = new_lang
		_rebuild()

func set_runtime_preferences(data: Dictionary) -> void:
	## Restore persisted preferences without triggering game actions.
	var old := [language, difficulty, camera_mode, graphics_mode, sensitivity_mode, master_volume, haptics_enabled, reduced_motion, reticle_style, anchor_assist,sfx_volume,ambience_volume,cue_volume,touch_layout]
	var code := str(data.get("language", language))
	if code in ["en", "ar"]:
		language = code
	var next_difficulty := str(data.get("difficulty", difficulty))
	if next_difficulty in ["easy", "normal", "hard"]:
		difficulty = next_difficulty
	var next_camera := str(data.get("camera", camera_mode))
	if next_camera in ["fpp", "tpp"]:
		camera_mode = next_camera
	var next_graphics := str(data.get("graphics", graphics_mode))
	if next_graphics in ["performance", "balanced", "quality"]:
		graphics_mode = next_graphics
	var next_sens := str(data.get("sensitivity", sensitivity_mode))
	if next_sens in ["low", "normal", "high"]:
		sensitivity_mode = next_sens
	var incoming_volume := clampi(int(data.get("volume", master_volume)), 0, 100)
	master_volume = 0 if incoming_volume < 25 else 50 if incoming_volume < 75 else 100
	for key:String in ["sfx_volume","ambience_volume","cue_volume"]:
		var v:=clampi(int(data.get(key,get(key))),0,100)
		set(key,0 if v<25 else 50 if v<75 else 100)
	haptics_enabled = bool(data.get("haptics", haptics_enabled))
	reduced_motion=bool(data.get("reduced_motion",reduced_motion))
	anchor_assist=bool(data.get("anchor_assist",anchor_assist))
	var style:=str(data.get("reticle",reticle_style))
	if style in ["standard","focus","contrast"]:reticle_style=style
	touch_layout=TouchLayout.normalize(data.get("touch_layout",touch_layout))
	var now := [language, difficulty, camera_mode, graphics_mode, sensitivity_mode, master_volume, haptics_enabled, reduced_motion, reticle_style, anchor_assist,sfx_volume,ambience_volume,cue_volume,touch_layout]
	if old != now and (screen == "settings" or old[0] != now[0] or (screen=="game" and (old[3]!=now[3] or old[8]!=now[8] or old[13]!=now[13]))):
		_rebuild()

func set_touch_controls(enabled: bool) -> void:
	if touch_enabled != enabled:
		touch_enabled = enabled
		_rebuild()

func set_difficulty(value: String) -> void:
	difficulty = value
	if screen == "settings":
		_rebuild()

func set_camera(value: String) -> void:
	if value not in ["fpp", "tpp"]:
		return
	camera_mode = value
	_data["camera"] = value
	if screen == "settings":
		_rebuild()
	elif screen == "game":
		_refresh_hud()

func update_hud(data: Dictionary) -> void:
	# A held finger must not resume attacking after a compact stance ends.
	if bool(data.get("foldframe_compact",false)) or bool(data.get("foldframe_transition",false)):_cancel_attack_holds()
	# Merge so callers can update the status or one value without resetting everything else.
	_data.merge(data, true)
	var unlocks: Dictionary = _data.get("unlocks", {}) if _data.get("unlocks", {}) is Dictionary else {}
	var lamp_available := bool(_data.get("lamp_available", false))
	var changed := unlocks != _last_unlocks or lamp_available != _last_lamp_available
	if changed:
		_last_unlocks = unlocks.duplicate(true)
		_last_lamp_available = lamp_available
		if screen == "game":
			_rebuild()
	if screen == "game":
		_refresh_hud()

func _menu_field() -> void:
	# Optional original key art replaces only the title background; missing art
	# is a safe fallback to the live 3D scene and the original signal motif.
	_menu_has_art = ResourceLoader.exists(TITLE_ART_PATH)
	if _menu_has_art:
		var title_art := load(TITLE_ART_PATH) as Texture2D
		if is_instance_valid(title_art):
			var art := _texture(_bleed_rect(), title_art, Color.WHITE, null, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
			art.flip_h = language == "ar"
		else:
			_menu_has_art = false
	var c := _texture(_bleed_rect(), FIELD_ART if _menu_has_art else FIELD, Color.WHITE, null, TextureRect.STRETCH_SCALE)
	c.flip_h = language == "ar"

func _overlay_field() -> void:
	_color_rect(_bleed_rect(), Color(0.026, 0.053, 0.069, 0.92))
	var field := _texture(_bleed_rect(), FIELD, Color(0.83, 0.92, 0.90, 0.55), null, TextureRect.STRETCH_SCALE)
	field.flip_h = language == "ar"

func _menu_rule(x: float, y: float, w: float) -> void:
	_color_rect(_lead(x, y, w, 1.5), Color(0.54, 0.69, 0.66, 0.42))
	_color_rect(_lead(x, y, minf(28, w), 3.2), AMBER)

func _build_menu() -> void:
	_menu_field()
	var w := _virtual.x
	var h := _virtual.y
	_texture(_lead(52, 37, 68, 68), MARK)
	_label(_lead(136, 42, 420, 27), tr_ui("ASTERION  /  DORMANT SIGNAL", "أستريون  /  إشارة خامدة"), 18, AMBER, true)
	_label(_lead(136, 69, 420, 22), tr_ui("OFFLINE SCI-FI ADVENTURE", "مغامرة خيال علمي دون اتصال"), 15, MUTED, false)
	var title_align := HORIZONTAL_ALIGNMENT_RIGHT if language == "ar" else HORIZONTAL_ALIGNMENT_LEFT
	_label(_lead(52, h * 0.158, 630, 89), "SCRAPSTORM", 68, BRIGHT, true, title_align, null, false, true)
	_label(_lead(56, h * 0.164 + 101, 560, 40), tr_ui("THE LAST SPARK", "آخر شرارة"), 25, AMBER, true, title_align)
	_menu_rule(56, h * 0.164 + 148, 458)
	_label(_lead(56, h * 0.164 + 156, 520, 59), tr_ui("An ark adrift. A signal that never should have arrived.", "سفينة نجاة تائهة، وإشارة ما كان يجب أن تصل."), 21, MUTED, false, title_align)
	var menu_x := 54.0
	var menu_y := maxf(338.0, h * 0.47)
	var menu_w := 492.0
	if has_save:
		_button(_lead(menu_x, menu_y, menu_w, 86), tr_ui("CONTINUE", "متابعة القصة"), "continue", null, "continue", AMBER, true, true, false, 26)
		menu_y += 94.0
	_button(_lead(menu_x, menu_y, menu_w, 86), tr_ui("NEW STORY", "قصة جديدة"), "new_game_confirm" if has_save else "new_game", null, "new_game", AMBER, not has_save, true, false, 26)
	_button(_lead(menu_x, menu_y + 94, 238, 86), tr_ui("DEV STAGES", "مراحل المطور"), "developer_menu", null, "challenge", TEAL, false, true, false, 20)
	_button(_lead(menu_x + 254, menu_y + 94, 238, 86), tr_ui("SETTINGS", "الإعدادات"), "settings", null, "settings", MUTED, false, true, false, 20)
	if not has_save:
		var catalog_counts:=[CampaignCatalog.CHAPTERS.size(),CampaignCatalog.SECTORS.size()]
		var summary:=tr_ui("%d CHAPTERS  /  %d SECTORS","الفصول: %d  /  المناطق: %d")%catalog_counts
		_label(_lead(menu_x + 4, menu_y + 191, menu_w - 8, 42), summary, 17, MUTED, true)
	if not OS.has_feature("mobile") and not touch_enabled:
		_button(_lead(menu_x, h - 100, 125, 88), tr_ui("EXIT", "خروج"), "quit", null, "quit", MUTED, false, true, true, 17)
	var signal_x := 688.0 if language == "en" else 52.0
	var signal_w := w - 740.0
	var center_x := signal_x + signal_w * 0.52
	if not _menu_has_art:
		var signal_mark := _texture(_r(center_x - 74, h * 0.312, 148, 148), MARK, Color(1.0, 0.86, 0.61, 0.72))
		var glow := signal_mark.create_tween().set_loops()
		glow.tween_property(signal_mark, "modulate:a", 0.92, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		glow.tween_property(signal_mark, "modulate:a", 0.56, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_label(_r(signal_x, h * 0.178, signal_w, 28), "S I G N A L   1 2", 22, AMBER, true, HORIZONTAL_ALIGNMENT_CENTER, null, false, true)
		_label(_r(signal_x, h * 0.222, signal_w, 30), tr_ui("LAST KNOWN TRANSMISSION", "آخر إرسال مُسجّل"), 17, MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	if not _menu_has_art:
		var quote_col := Color(0.023, 0.059, 0.077, 0.80)
		var quote_rect := _r(signal_x, h - (190.0 if _menu_has_art else 225.0), signal_w, 136 if _menu_has_art else 171)
		_panel(quote_rect, quote_col, Color(0.46, 0.62, 0.59, 0.54), 6)
		_color_rect(_r(signal_x + 3, quote_rect.position.y + 4, 3, quote_rect.size.y - 8), AMBER)
		_label(_r(signal_x + 24, quote_rect.position.y + 14, signal_w - 48, 26), tr_ui("BLACK BOX  •  TRANSMISSION 12", "الصندوق الأسود  •  الإرسال ١٢"), 17, AMBER, true)
		_label(_r(signal_x + 24, quote_rect.position.y + 39, signal_w - 48, quote_rect.size.y - 50), tr_ui("ATTEMPT 11 TERMINATED. MEMORY PURGED.\nINITIATE ATTEMPT 12.", "انتهت المحاولة ١١. مُحيت الذاكرة.\nابدأ المحاولة ١٢."), 20 if _menu_has_art else 24, BRIGHT, false, -1, null, true)
	var build_version:=str(ProjectSettings.get_setting("application/config/version","")).get_slice("-",0)
	var footer:=tr_ui("OFFLINE CAMPAIGN","قصة بدون اتصال")
	if not build_version.is_empty():footer+=tr_ui("  ·  v","  ·  الإصدار ")+build_version
	_label(_r(signal_x, h - 44, signal_w, 24), footer, 14, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)

func _overlay_header(title: String, subtitle: String, brand := "02") -> void:
	_overlay_field()
	_texture(_r(54, 43, 63, 63), MARK)
	var localized_sections:={"SETTINGS":"الإعدادات","PAUSE":"توقف مؤقت","LOG":"السجل","MODES":"الأنماط","EXPEDITION":"الاستكشاف","NEW STORY":"قصة جديدة","EXIT":"الخروج","FINAL":"النهاية","WORKSHOP":"الورشة"}
	if language=="ar" and localized_sections.has(brand):
		# Preserve the original game wordmark, but shape the translated
		# section in its own Arabic font and bounds; no mixed-direction text.
		_label(_r(133,43,174,27),"SCRAPSTORM  /",23,AMBER,true,HORIZONTAL_ALIGNMENT_LEFT,null,false,true)
		_label(_r(311,42,212,31),str(localized_sections[brand]),22,AMBER,true,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		_label(_r(133, 43, 390, 27), "SCRAPSTORM  /  " + brand, 23, AMBER, true, HORIZONTAL_ALIGNMENT_LEFT, null, false, true)
	_label(_r(133, 71, 390, 22), tr_ui("THE LAST SPARK", "آخر شرارة"), 15, MUTED, true, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_r(54, 118, _virtual.x - 108, 76), title, 49, BRIGHT, true)
	_label(_r(56, 194, _virtual.x - 112, 36), subtitle, 22, MUTED)
	_color_rect(_r(54, 244, _virtual.x - 108, 1), Color(0.43, 0.62, 0.59, 0.46))
	_color_rect(_r(54, 243, 54, 3), AMBER)

func _build_pause() -> void:
	_overlay_header(tr_ui("SIGNAL HELD", "الإشارة معلقة"), tr_ui("Take a moment. The world will wait.", "خذ لحظة. العالم سينتظر."), "PAUSE")
	var mid := _virtual.x * 0.5
	var x := mid - 280
	var width:=minf(1040.0,_virtual.x-116.0)
	var left:=mid-width*.5
	var col:=(width-22.0)*.5
	var y:=283.0
	_button(_r(left,y,col,110),tr_ui("RESUME","استمرار"),"resume",null,"continue",AMBER,true,true,false,28)
	_button(_r(left+col+22,y,col,110),tr_ui("SIGNAL ARCHIVE","أرشيف الإشارات"),"archive",null,"archive",TEAL,false,true,false,26)
	_button(_r(left,y+128,col,110),tr_ui("SETTINGS","الإعدادات"),"settings",null,"settings",TEAL,false,true,false,26)
	_button(_r(left+col+22,y+128,col,110),tr_ui("RETURN TO TITLE","العودة للقائمة"),"menu",null,"back",MUTED,false,true,false,26)
	if _expedition_active:
		var saved:=tr_ui("%d discoveries · +%d scrap saved to story"%[_expedition_discoveries,_expedition_saved_scrap],"اكتشافات %d · حُفظت %d خردة في القصة"%[_expedition_discoveries,_expedition_saved_scrap])
		_panel(_r(mid-520,_virtual.y-172,1040,138),Color(.04,.10,.12,.96),EDGE,8)
		_color_rect(_r(mid-520,_virtual.y-171,3,136),TEAL)
		_label(_r(mid-490,_virtual.y-158,980,44),saved,27,TEAL,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(mid-490,_virtual.y-104,980,48),tr_ui("Combat salvage and workshop upgrades reset on return.","تُصفَّر خردة القتال وترقيات الورشة عند العودة."),22,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	else:
		_label(_r(mid-350,_virtual.y-83,700,31),tr_ui("Progress is stored at campaign checkpoints.","يتم حفظ التقدم عند نقاط التفتيش في القصة."),18,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)

func _archive_touch_height()->float:
	# Reserve actual screen pixels, not only virtual coordinates.
	return maxf(104.0,ceilf(48.0/maxf(_scale,.1))+2.0)

func _archive_page_size()->int:
	if _scale>=.60:return 3
	var h:=_archive_touch_height()
	var body_top:=250.0+h+10.0
	var body_bottom:=_virtual.y-h-22.0
	return clampi(floori((body_bottom-body_top+6.0)/(h+6.0)),1,3)

func _build_archive()->void:
	_overlay_header(tr_ui("SIGNAL ARCHIVE","أرشيف الإشارات"),tr_ui("Your discoveries, decisions and abilities. No unrecovered records.","اكتشافاتك وقراراتك وقدراتك. لا سجلات غير مستعادة."),"LOG")
	var width:=_virtual.x-116.0
	var compact:=_scale<.60
	var touch_h:=_archive_touch_height() if compact else 80.0
	var filter_y:=250.0 if compact else 263.0
	var body_top:=filter_y+touch_h+10.0 if compact else 349.0
	var footer_y:=_virtual.y-touch_h-12.0 if compact else _virtual.y-102.0
	var body_h:=footer_y-10.0-body_top if compact else 261.0
	var row_h:=touch_h if compact else 82.0
	var row_gap:=6.0 if compact else 5.0
	var tabs:=[["story",tr_ui("STORY","القصة")],["echo",tr_ui("ECHOES","الأصداء")],["relic",tr_ui("RELICS","الآثار")],["decision",tr_ui("CHOICES","القرارات")]]
	var tab_width:=(width-36)/4.0
	for i in range(tabs.size()):
		var row:Array=tabs[i]
		_button(_r(58+i*(tab_width+12),filter_y,tab_width,touch_h),row[1],"archive_filter",row[0],"",AMBER if _archive_filter==row[0] else TEAL,_archive_filter==row[0],true,true,21)
	var filtered:Array=[]
	for row:Dictionary in _archive_rows:
		if row.get("category")==_archive_filter:filtered.append(row)
	var per_page:=_archive_page_size()
	_archive_selected=clampi(_archive_selected,0,maxi(0,filtered.size()-1))
	# Preserve the selected discovery when the safe viewport changes.
	if _archive_page_size_last!=0 and _archive_page_size_last!=per_page:
		_archive_page=floori(float(_archive_selected)/per_page)
	_archive_page_size_last=per_page
	var last_page:=maxi(0,ceili(float(filtered.size())/per_page)-1)
	_archive_page=clampi(_archive_page,0,last_page)
	var left:=width*(.36 if compact else .43)
	var right_x:=58+left+18
	var right_w:=width-left-18
	if filtered.is_empty():
		_panel(_r(58,body_top,width,body_h),Color(.04,.09,.11,.95),EDGE)
		_label(_r(81,body_top+35,width-46,minf(148,body_h-45)),tr_ui("No discoveries in this collection yet.","لا توجد اكتشافات في هذه المجموعة بعد."),28,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	else:
		for i in range(_archive_page*per_page,mini(_archive_page*per_page+per_page,filtered.size())):
			var row:Dictionary=filtered[i]
			var y:=body_top+(0.0 if compact else 5.0)+float(i-_archive_page*per_page)*(row_h+row_gap)
			_button(_r(58,y,left,row_h),str(row.title),"archive_entry",i,"",AMBER if _archive_selected==i else TEAL,_archive_selected==i,true,false,20)
		var current:Dictionary=filtered[_archive_selected]
		_panel(_r(right_x,body_top,right_w,body_h),Color(.04,.09,.11,.94),EDGE)
		_label(_r(right_x+21,body_top+12,right_w-42,32),str(current.subtitle),17,TEAL,true)
		_label(_r(right_x+21,body_top+(43 if compact else 50),right_w-42,42 if compact else 47),str(current.title),28,BRIGHT,true)
		_color_rect(_r(right_x+21,body_top+(88 if compact else 104),right_w-42,1),EDGE)
		var body_offset:=96.0 if compact else 113.0
		_hud["archive_body"]=_label(_r(right_x+21,body_top+body_offset,right_w-42,body_h-body_offset-13.0),str(current.body),22,MUTED,false,-1,null,true)
	var footer_h:=touch_h if compact else 86.0
	var nav_w:=maxf(132.0,footer_h)
	if filtered.size()>per_page:
		_button(_r(58,footer_y,nav_w,footer_h),tr_ui("PREV","السابق"),"archive_prev",null,"",EDGE,false,_archive_page>0,true,18)
		_label(_r(64+nav_w,footer_y+6,100,footer_h-16),"%d / %d"%[_archive_page+1,last_page+1],19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER,null,false,true)
		_button(_r(170+nav_w,footer_y,nav_w,footer_h),tr_ui("NEXT","التالي"),"archive_next",null,"",EDGE,false,_archive_page<last_page,true,18)
	_button(_r(_virtual.x-268,footer_y,210,footer_h),tr_ui("RETURN","رجوع"),"archive_back",null,"back",AMBER,false,true,true,22)

func _build_developer_stages()->void:
	_overlay_header(tr_ui("DEVELOPER STAGES","مراحل المطور"),tr_ui("QA only · chapter test runs do not modify story progress","اختبارات مؤقتة · لن تتغير القصة المحفوظة"),"QA")
	var width:=(_virtual.x-128.0)/2.0
	var start:=_developer_page*8
	for i in range(start,mini(start+8,CampaignCatalog.CHAPTERS.size())):
		var row:=CampaignCatalog.CHAPTERS[i] as Dictionary
		var col:=(i-start)%2
		if language=="ar":col=1-col
		var line:=floori(float(i-start)/2.0)
		var title:="%02d  ·  %s"%[i+1,str(row.ar if language=="ar" else row.title)]
		_button(_r(56+col*(width+16),260+line*84,width,74),title,"developer_stage",i,"arrow",AMBER if i==start else TEAL,false,true,false,23)
	_button(_r(56,_virtual.y-96,180,80),tr_ui("BACK","رجوع"),"menu_cancel",null,"back",MUTED,false,true,true,20)
	_button(_r(_virtual.x/2-230,_virtual.y-96,130,80),tr_ui("PREV","السابق"),"developer_page",_developer_page-1,"back",TEAL,false,_developer_page>0,true,18)
	_label(_r(_virtual.x/2-90,_virtual.y-96,180,80),"%d / 3"%(_developer_page+1),22,BRIGHT,true,HORIZONTAL_ALIGNMENT_CENTER,null,false,true)
	_button(_r(_virtual.x/2+100,_virtual.y-96,130,80),tr_ui("NEXT","التالي"),"developer_page",_developer_page+1,"arrow",TEAL,false,_developer_page<2,true,18)
	if has_save:
		_button(_r(_virtual.x-290,_virtual.y-96,234,80),tr_ui("EXPEDITIONS","الاستكشاف"),"expeditions_menu",null,"interact",TEAL,false,true,true,18)

func _build_challenge() -> void:
	_overlay_header(tr_ui("BEYOND THE CAMPAIGN", "خارج القصة"), tr_ui("Choose a standalone run. Your story checkpoints remain intact.", "اختر تجربة مستقلة. تبقى نقاط حفظ قصتك كما هي."), "MODES")
	var width := _virtual.x - 124.0
	var each := (width - 36.0) / 3.0
	var entries := [
		{"title": tr_ui("75 SECOND TRIAL", "تحدي ٧٥ ثانية"), "body": tr_ui("Beat the clock. Keep the spark alive.", "قاتل حتى ينتهي الوقت."), "id": "time", "num": "01", "icon": "challenge", "accent": AMBER},
		{"title": tr_ui("FREE ROAM", "استكشاف حر"), "body": tr_ui("Explore without campaign pressure.", "استكشف العالم على مهلك."), "id": "free", "num": "02", "icon": "interact", "accent": TEAL},
		{"title": tr_ui("NIGHT TERROR", "ليلة الرعب"), "body": tr_ui("Survive the Erased in the dark.", "انجُ من الممسوحين في الظلام."), "id": "terror", "num": "03", "icon": "shield", "accent": RED}
	]
	for i: int in range(entries.size()):
		var entry: Dictionary = entries[i]
		var x := 62.0 + float(i) * (each + 18.0)
		var y := 267.0
		_panel(_r(x, y, each, 327), Color(0.045, 0.105, 0.13, 0.95), Color(0.41, 0.58, 0.57, 0.64), 7)
		_color_rect(_r(x + 2, y + 2, each - 4, 3), entry.accent)
		_label(_r(x + 18, y + 14, each - 36, 32), "RUN  /  " + entry.num, 17, entry.accent, true, HORIZONTAL_ALIGNMENT_LEFT, null, false, true)
		_texture(_r(x + each / 2 - 33, y + 53, 66, 66), _icon(entry.icon), entry.accent)
		_label(_r(x + 14, y + 124, each - 28, 48), entry.title, 28, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x + 20, y + 169, each - 40, 61), entry.body, 18, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, null, true)
		_button(_r(x + 16, y + 232, each - 32, 86), tr_ui("BEGIN", "ابدأ"), "challenge", entry.id, "arrow", entry.accent, i == 0, true, true, 24)
	if has_save:
		_button(_r(62,_virtual.y-112,304,96),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",AMBER,true,true,true,22)
	_button(_r(_virtual.x - 272, _virtual.y - 102, 214, 86), tr_ui("BACK", "رجوع"), "menu_cancel", null, "back", MUTED, false, true, true, 22)

func _build_expeditions()->void:
	_overlay_header(tr_ui("RETURN TO THE WORLDS","العودة إلى العوالم"),tr_ui("Discovery rewards save to story. Combat salvage and upgrades stay in the run.","تُحفظ مكافآت الاكتشاف في القصة. خردة القتال والترقيات للجولة فقط."),"EXPEDITION")
	var colors:=["8eb7c8","c88c5d","a5d9e3","809fb5","d5bb82","b3a2e7","90c8b0","d4a5e6","e2b276","7fd8b5","66e5db"]
	var icons:=["archive","forge","pulse","lamp","camera","thread","magnet","prism","inertia","foldframe","counterpart"]
	var width:=_virtual.x-116.0
	var cols:=6 if CampaignCatalog.SECTORS.size()>10 else (5 if CampaignCatalog.SECTORS.size()>8 else 4)
	var each:=(width-14.0*(cols-1))/cols
	for index in range(CampaignCatalog.SECTORS.size()):
		var unlocked:=_expedition_unlocked.has(index)
		var col:=index%cols if language=="en" else cols-1-index%cols
		var x:=58.0+col*(each+14.0)
		var y:=260.0+floori(float(index)/cols)*151.0
		var tone:=Color(colors[index]) if unlocked else MUTED.darkened(.30)
		var title:=str(CampaignCatalog.SECTORS_AR[index] if language=="ar" else CampaignCatalog.SECTORS[index]) if unlocked else tr_ui("SIGNAL SEALED","إشارة مختومة")
		var b:=_button(_r(x,y,each,140),"","expedition_begin",index,"",tone,false,unlocked,true,22,9)
		var stat:Dictionary=_expedition_stats.get(index,{}) if unlocked else {}
		var total:int=maxi(0,int(stat.get("total",0)))
		var owned:int=clampi(int(stat.get("recovered",0)),0,total)
		b.accessibility_name=title+" "+(tr_ui("Available","متاح") if unlocked else tr_ui("Locked","مغلق"))
		if unlocked and total>0:b.accessibility_name+=tr_ui(" · Explore · %d of %d recovered"%[owned,total]," · استكشف · استُعيد %d من %d"%[owned,total])
		if unlocked:
			var path:="res://assets/ui/expeditions/sector_%02d.jpg"%(index+1)
			var preview:=load(path) as Texture2D if ResourceLoader.exists(path) else null
			if preview:_texture(_r(3,3,each-6,134),preview,Color.WHITE,b,TextureRect.STRETCH_SCALE)
		var n:="%02d"%(index+1)
		var text_tone:=tone.lightened(.22) if unlocked else MUTED
		_label(_r(12,5,each-24,38),n,18,text_tone,true,HORIZONTAL_ALIGNMENT_LEFT,b,false,true)
		_texture(_r(each-49,9,33,33),_icon(icons[index] if unlocked else "shield"),text_tone,b)
		_label(_r(12,44,each-24,54),title,20 if cols>=5 else 23,BRIGHT if unlocked else MUTED,true,HORIZONTAL_ALIGNMENT_CENTER,b)
		var footer:=tr_ui("EXPLORE","استكشف") if unlocked else tr_ui("STORY LOCKED","مغلق بالقصة")
		if unlocked and total>0:footer=tr_ui("%d/%d  RECOVERED"%[owned,total],"استُعيد  %d/%d"%[owned,total])
		_label(_r(12,103,each-24,33),footer,15,text_tone,true,HORIZONTAL_ALIGNMENT_CENTER,b)
		if unlocked and total>0:
			_color_rect(_r(12,134,each-24,3),Color(0.10,0.19,0.22,1),b)
			var fraction:=float(owned)/total
			if fraction>0:
				var width_progress:float=(each-24)*fraction
				var start:float=12.0 if language=="en" else each-12.0-width_progress
				_color_rect(_r(start,134,width_progress,3),text_tone,b)
	_button(_r(_virtual.x-306,_virtual.y-126,248,110),tr_ui("RETURN","رجوع"),"expeditions_back",null,"back",AMBER,false,true,true,22)

func _build_new_confirm() -> void:
	_overlay_header(tr_ui("START OVER?", "ابدأ من جديد؟"), tr_ui("Your current story progress will be replaced.", "سيتم استبدال تقدم قصتك الحالي."), "NEW STORY")
	var mid := _virtual.x * 0.5
	_panel(_r(mid - 445, 282, 890, 233), Color(0.06, 0.10, 0.12, 0.97), RED, 9)
	_texture(_r(mid - 29, 303, 58, 58), _icon("new_game"), AMBER)
	_label(_r(mid - 395, 368, 790, 54), tr_ui("Restart the transmission from the beginning.", "أعد الإرسال من البداية."), 29, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_r(mid - 395, 429, 790, 58), tr_ui("This begins a fresh campaign, not a challenge run.", "ستبدأ قصة جديدة، وليس مجرد تحدٍ."), 21, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	_button(_r(mid - 445, 546, 428, 91), tr_ui("CANCEL", "إلغاء"), "menu_cancel", null, "back", TEAL, false, true, true, 25)
	_button(_r(mid + 17, 546, 428, 91), tr_ui("START NEW STORY", "ابدأ قصة جديدة"), "new_game", null, "new_game", AMBER, true, true, true, 25)

func _build_exit_confirm() -> void:
	_overlay_header(tr_ui("LEAVE ASTERION?", "مغادرة أستيريون؟"), tr_ui("Your saved checkpoint remains available.", "ستظل نقطة الحفظ متاحة."), "EXIT")
	var mid := _virtual.x * 0.5
	_panel(_r(mid - 440, 282, 880, 200), Color(0.055, 0.10, 0.12, 0.97), EDGE, 9)
	_label(_r(mid - 390, 312, 780, 134), tr_ui("You can resume the transmission from your last checkpoint.", "يمكنك متابعة الإرسال من آخر نقطة حفظ."), 26, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	_button(_r(mid - 440, 546, 426, 94), tr_ui("RETURN", "رجوع"), "menu", null, "back", TEAL, false, true, true, 24)
	_button(_r(mid + 14, 546, 426, 94), tr_ui("EXIT GAME", "خروج من اللعبة"), "quit", null, "quit", AMBER, true, true, true, 24)

func _build_cinematic() -> void:
	# Camera and live world remain visible between the letterbox bars.
	var h := _virtual.y
	var w := _virtual.x
	_color_rect(_r(0, 0, w, 40), Color(0.012, 0.024, 0.034, 0.97))
	_color_rect(_r(0, h - 111, w, 111), Color(0.012, 0.024, 0.034, 0.97))
	_color_rect(_lead(35, 13, 34, 2), AMBER)
	_hud["cinematic_brand"] = _label(_lead(83, 5, 520, 29), tr_ui("TRANSMISSION  /  BLACK BOX", "إرسال  /  الصندوق الأسود"), 15, MUTED, true)
	var p := _bar(_r(0, h - 111, w, 3), Color(AMBER.r, AMBER.g, AMBER.b, 0.76))
	p.max_value = 1.0
	_hud["cinematic_progress"] = p
	var arrival:=not _cinematic_title.is_empty()
	_hud["cinematic_title"] = _label(_lead(35, h - 105, w - 270, 39 if arrival else 27), tr_ui("BLACK BOX", "الصندوق الأسود"), 26 if arrival else 15, AMBER, true)
	_hud["cinematic_caption"] = _label(_lead(35, h - (63 if arrival else 77), w - 270, 54 if arrival else 66), "", 20 if arrival else 25, BRIGHT, false, -1, null, true)
	var skip := _button(_lead(w - 195, h - 100, 160, 86), tr_ui("SKIP", "تجاوز"), "cinematic_skip", null, "skip", MUTED, false, true, true, 20)
	_hud["cinematic_skip"] = skip

func _refresh_cinematic() -> void:
	if not _hud.has("cinematic_progress"):
		return
	var p: ProgressBar = _hud["cinematic_progress"]
	if not is_equal_approx(p.value, _cinematic_progress):
		p.value = _cinematic_progress
	_set_label("cinematic_caption", _cinematic_caption)
	_set_label("cinematic_brand", tr_ui("TRANSMISSION  /  BLACK BOX", "إرسال  /  الصندوق الأسود") if _cinematic_title.is_empty() else tr_ui("ASTERION  /  RETURN SIGNAL", "أستيريون  /  إشارة العودة"))
	_set_label("cinematic_title", tr_ui("BLACK BOX", "الصندوق الأسود") if _cinematic_title.is_empty() else _cinematic_title)
	var skip: Button = _hud["cinematic_skip"]
	skip.visible = _cinematic_skippable

func _build_loading() -> void:
	_color_rect(_bleed_rect(),Color("#08141d"))
	var w:=_virtual.x;var h:=_virtual.y;var mid:=w*.5;var center:=h*.5
	var card_w:=minf(820.0,w-108.0);var x:=mid-card_w*.5;var y:=center-255.0
	_panel(_r(x,y,card_w,510),Color("#101f29"),Color("#35505a"),9)
	_color_rect(_r(x+24,y+2,card_w-48,2),AMBER)
	_texture(_r(mid-42,y+30,84,84),MARK)
	_label(_r(x+30,y+125,card_w-60,35),tr_ui("RESTORING SIGNAL","استعادة الإشارة"),23,AMBER,true,HORIZONTAL_ALIGNMENT_CENTER)
	var title:=tr_ui("PREPARING THE WORLD","تهيئة العالم")
	if _loading_sector>=0:title=str(CampaignCatalog.SECTORS_AR[_loading_sector] if language=="ar" else CampaignCatalog.SECTORS[_loading_sector])
	_label(_r(x+26,y+170,card_w-52,65),title,39,BRIGHT,true,HORIZONTAL_ALIGNMENT_CENTER)
	var steps:=[tr_ui("BUILD SECTOR","بناء المنطقة"),tr_ui("FIRST FRAME","الإطار الأول")]
	for i in 2:
		var sy:=y+270.0+i*72.0
		_panel(_r(x+38,sy,card_w-76,58),Color("#0b1b25"),Color("#29434e"),6)
		var rtl:=language=="ar"
		var number_x:=x+card_w-106 if rtl else x+52
		var track_x:=x+card_w-113 if rtl else x+110
		var title_x:=x+222 if rtl else x+130
		var status_x:=x+54 if rtl else x+card_w-222
		var number:=_label(_r(number_x,sy+3,54,52),"0%d"%(i+1),20,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER,null,false,true)
		_hud["load_number_%d"%i]=number
		_hud["load_track_%d"%i]=_color_rect(_r(track_x,sy+12,3,34),MUTED)
		_label(_r(title_x,sy+3,card_w-365,52),str(steps[i]),23,BRIGHT,true,HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT)
		_hud["load_status_%d"%i]=_label(_r(status_x,sy+3,168,52),"",18,MUTED,true,HORIZONTAL_ALIGNMENT_LEFT if rtl else HORIZONTAL_ALIGNMENT_RIGHT)
	_hud["load_footer"]=_label(_r(x+38,y+428,card_w-76,44),"",20,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	_refresh_loading()

func _refresh_loading()->void:
	if not _hud.has("load_status_0"):return
	var status0:=tr_ui("COMPLETE","مكتمل") if _loading_built else tr_ui("PREPARING","قيد التهيئة")
	var status1:=tr_ui("COMPLETE","مكتمل") if _loading_warming else (tr_ui("DRAWING","قيد الرسم") if _loading_built else tr_ui("WAITING","في الانتظار"))
	_set_label("load_status_0",status0);_set_label("load_status_1",status1)
	for i in 2:
		var tone:=TEAL if (i==0 and _loading_built) or (i==1 and _loading_warming) else (AMBER if (i==0 and not _loading_built) or (i==1 and _loading_built) else MUTED)
		var status:Label=_hud["load_status_%d"%i];status.add_theme_color_override("font_color",tone)
		var number:Label=_hud["load_number_%d"%i];number.add_theme_color_override("font_color",tone)
		var track:ColorRect=_hud["load_track_%d"%i];track.color=tone
	_set_label("load_footer",tr_ui("Preparing visual effects before play.","تهيئة المؤثرات البصرية قبل اللعب.") if _loading_warming else (tr_ui("Initializing the scene renderer.","تهيئة عارض المشهد.") if _loading_built else tr_ui("Assembling the world and its assets.","تجميع العالم وأصوله.")))

func _build_notice() -> void:
	_overlay_field()
	var mid := _virtual.x * 0.5
	_texture(_r(mid - 58, 58, 116, 116), MARK)
	_label(_r(mid - 520, 185, 1040, 125), _notice_title, 54, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	_color_rect(_r(mid - 160, 325, 320, 2), AMBER)
	_panel(_r(mid - 510, 358, 1020, 190), Color(0.04, 0.09, 0.11, 0.93), EDGE)
	_label(_r(mid - 476, 374, 952, 158), _notice_body, 27, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	_button(_r(mid - 260, _virtual.y - 125, 520, 108 if _compact_touch_targets() else 90), _notice_caption, _notice_event, _notice_value, "arrow", AMBER, true, true, true, 25)

func _settings_segment(button:Button,selected:bool,tab:bool=false)->void:
	# The actual selection is shown with a machined amber rail and text,
	# rather than filling a whole option with an unrelated bright hue.
	var surface:=Color("#302b24") if selected else Color("#141d24")
	var edge:=Color("#eab477") if selected else Color("#566469")
	var foreground:=Color("#ffd89a") if selected else BRIGHT
	for key:String in ["normal","hover","pressed"]:
		var color:=surface.lightened(.045 if key=="hover" else (.085 if key=="pressed" else 0.))
		var plate:=_box_style(color,edge,3,0,16)
		if selected:plate.border_width_bottom=3
		elif not tab:plate.border_width_bottom=1
		if key!="normal":plate.border_width_top=1;plate.border_width_left=1;plate.border_width_right=1
		button.add_theme_stylebox_override(key,plate)
	for key:String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:button.add_theme_color_override(key,foreground)

func _selector_button(rect: Rect2, title: String, key: String, value: Variant, selected: bool, font_size := 22, show_check := true) -> void:
	var choice := _button(rect, title, key, value, "check" if selected and show_check else "", AMBER if selected else EDGE, selected, true, true, font_size)
	if screen=="settings":_settings_segment(choice,selected)
	choice.accessibility_description = tr_ui("Selected", "محدد") if selected else tr_ui("Not selected", "غير محدد")

func _compact_touch_targets()->bool:
	# Android safe-area scale and canvas stretch can hide the physical size.
	# Use the same 108-unit targets as the tested A13 in-game utility stack
	# whenever system insets are reserved, even if the logical viewport is large.
	return touch_enabled and (_scale*86.0<47.9 or not _safe_rect.size.is_equal_approx(_viewport_size))

func _settings_tabs() -> void:
	# Four navigation targets above the page, never in the gameplay HUD.
	var tab_h:=108.0 if _compact_touch_targets() else 86.0
	var tab_y:=8.0 if _compact_touch_targets() else 34.0
	var tabs_x:=_virtual.x-636.0
	var tabs:=[["general",tr_ui("GENERAL","عام"),"settings_general"],["display",tr_ui("DISPLAY","العرض"),"settings_display"],["comfort",tr_ui("COMFORT","الراحة"),"settings_comfort"],["audio",tr_ui("AUDIO","الصوت"),"settings_audio"]]
	for i in range(tabs.size()):
		var row:Array=tabs[i]
		var slot:=i if language=="en" else tabs.size()-1-i
		var tab:=_button(_r(tabs_x+slot*145,tab_y,135,tab_h),row[1],row[2],null,"",AMBER,_settings_page==row[0],true,true,17)
		_settings_segment(tab,_settings_page==row[0],true)

func _settings_back_button()->void:
	var height:=108.0 if _compact_touch_targets() else 86.0
	_button(_r(_virtual.x-272,_virtual.y-height-16,214,height),tr_ui("BACK","رجوع"),"settings_back",null,"back",AMBER,false,true,true,22)

func _build_settings() -> void:
	match _settings_page:
		"display":_build_runtime_settings()
		"comfort":_build_comfort_settings()
		"audio":_build_audio_settings()
		_:_build_general_settings()
	_settings_tabs()

func _build_comfort_settings()->void:
	_overlay_header(tr_ui("PLAY COMFORT","راحة اللعب"),tr_ui("Choose motion, aim and precise timing preferences.","اختر تفضيلات الحركة والتصويب والتوقيت."),"SETTINGS")
	var compact:=_compact_touch_targets()
	var button_h:=108.0 if compact else 86.0
	var width:=_virtual.x-116.0
	var rows:=[
		{"title":tr_ui("Motion effects","مؤثرات الحركة"),"subtitle":tr_ui("Reduce camera shake and hand bob","خفّف اهتزاز الكاميرا وحركة اليد"),"icon":"camera","key":"reduced_motion","selected":reduced_motion,"options":[[tr_ui("STANDARD","عادي"),false],[tr_ui("REDUCED","مخفف"),true]]},
		{"title":tr_ui("Aim marker","علامة التصويب"),"subtitle":tr_ui("Persistent center reference","مرجع ثابت في وسط الشاشة"),"icon":"interact","key":"reticle","selected":reticle_style,"options":[[tr_ui("STANDARD","عادي"),"standard"],[tr_ui("FOCUS DOT","نقطة"),"focus"],[tr_ui("HIGH CONTRAST","تباين عال"),"contrast"]]},
		{"title":tr_ui("Anchor timing","توقيت المرساة"),"subtitle":tr_ui("Arm once, latch at alignment","جهّزها مرة، تثبت عند المحاذاة"),"icon":"inertia","key":"anchor_assist","selected":anchor_assist,"options":[[tr_ui("PRECISE","دقيق"),false],[tr_ui("ASSISTED","مساعد"),true]]}
	]
	for i in range(rows.size()):
		var item:Dictionary=rows[i]
		var y:=(250.0 if compact else 260.0)+i*110.0
		_panel(_r(58,y,width,110 if compact else 102),Color(.06,.12,.14,.96),EDGE)
		var label_w:=width*.35
		var icon_x:=76.0 if language=="en" else 58+width-54
		var label_x:=124.0 if language=="en" else 58+width-label_w
		_texture(_r(icon_x,y+22,36,36),_icon(item.icon),AMBER)
		_label(_r(label_x,y+8,label_w-75,36),item.title,26,BRIGHT,true)
		_label(_r(label_x,y+44,label_w-75,52),item.subtitle,18,MUTED,false,-1,null,true)
		var xs:=58+label_w if language=="en" else 70.0
		var options:Array=item.options
		var slot:=(width-label_w-20.0-10.0*(options.size()-1))/options.size()
		for j in range(options.size()):
			var opt:Array=options[j];var column:=j if language=="en" else options.size()-1-j
			_selector_button(_r(xs+column*(slot+10.0),y+(1 if compact else 8),slot,button_h),str(opt[0]),str(item.key),opt[1],opt[1]==item.selected,18,false)
	# Small real reticle preview against both bright and dark samples.
	var mid:=_virtual.x*.5
	_label(_r(mid-123,592,246,20),tr_ui("AIM MARKER PREVIEW","معاينة علامة التصويب"),15,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER)
	for k in 2:
		var pos:=Vector2(mid-123+k*126,614)
		_panel(Rect2(pos,Vector2(120,75)),Color("#c3d5c9") if k==0 else Color("#09131d"),EDGE,5)
		var preview:=Reticle.new();preview.style=reticle_style;preview.compact_render=graphics_mode=="performance";preview.mouse_filter=Control.MOUSE_FILTER_IGNORE;_frame.add_child(preview);_place(preview,Rect2(pos+Vector2(41,18),Vector2(38,38)))
	_settings_back_button()

func _build_general_settings() -> void:
	_overlay_header(tr_ui("SYSTEM PREFERENCES", "إعدادات النظام"), tr_ui("Your experience. Your language. Your way.", "تجربتك ولغتك وطريقتك في اللعب."), "SETTINGS")
	var compact:=_compact_touch_targets()
	var button_h:=108.0 if compact else 86.0
	var x := 58.0
	var width := _virtual.x - 116.0
	var row_y := 250.0 if compact else 268.0
	var row_h := 104.0
	var label_w := width * 0.33
	# Three clearly grouped choices; no language selector competing with gameplay controls.
	var settings_rows := [
		{"title": tr_ui("Display language", "لغة العرض"), "subtitle": tr_ui("Text and menus", "النصوص والقوائم"), "icon": "language"},
		{"title": tr_ui("Combat difficulty", "صعوبة القتال"), "subtitle": tr_ui("Changes enemy pressure", "تغيّر قوة الأعداء"), "icon": "shield"},
		{"title": tr_ui("Camera", "الكاميرا"), "subtitle": tr_ui("Choose your perspective", "اختر منظورك"), "icon": "camera"}
	]
	for i: int in range(settings_rows.size()):
		var row: Dictionary = settings_rows[i]
		var yy: float = row_y + float(i) * (row_h + 12)
		_panel(_r(x, yy, width, row_h), Color(0.06, 0.12, 0.14, 0.94), Color(0.38, 0.56, 0.54, 0.45))
		var label_x := x + 70.0 if language == "en" else x + width - label_w
		var icon_x := x + 19.0 if language == "en" else x + width - 57.0
		_texture(_r(icon_x, yy + 30, 36, 36), _icon(row.icon), AMBER)
		_label(_r(label_x, yy + 13, label_w - 85, 40), row.title, 25, BRIGHT, true)
		_label(_r(label_x, yy + 52, label_w - 85, 32), row.subtitle, 17, MUTED)
		var choices_x := x + label_w if language == "en" else x + 12.0
		var choices_w := width - label_w - 12.0
		var opt_y := yy + (0.0 if compact else 9.0)
		var options:Array
		var selection_key:String
		var selected_value:String
		if i==0:
			selection_key="language";selected_value=language;options=[["English","en"],["العربية","ar"]]
		elif i==1:
			selection_key="difficulty";selected_value=difficulty;options=[[tr_ui("EASY","سهل"),"easy"],[tr_ui("NORMAL","عادي"),"normal"],[tr_ui("HARD","صعب"),"hard"]]
		else:
			selection_key="camera";selected_value=camera_mode;options=[[tr_ui("FIRST PERSON","الشخص الأول"),"fpp"],[tr_ui("THIRD PERSON","الشخص الثالث"),"tpp"]]
		var gap:=12.0 if options.size()==2 else 10.0
		var each:float=(choices_w-gap*(options.size()-1))/options.size()
		for j in range(options.size()):
			var column:=j if language=="en" or i==0 else options.size()-1-j
			_selector_button(_r(choices_x+column*(each+gap),opt_y,each,button_h),options[j][0],selection_key,options[j][1],selected_value==options[j][1])
	_settings_back_button()

func _build_runtime_settings() -> void:
	_overlay_header(tr_ui("DISPLAY & CONTROLS", "العرض والتحكم"), tr_ui("Tune the image, aiming and feedback.", "اضبط الصورة والتصويب والاستجابة."), "SETTINGS")
	var compact:=_compact_touch_targets()
	var button_h:=108.0 if compact else 86.0
	var width := _virtual.x - 116.0
	var half := (width - 20.0) * 0.5
	var entries := [
		{"title": tr_ui("Graphics preset", "جودة العرض"), "subtitle": tr_ui("Choose detail or smoothness", "وازن بين التفاصيل والسلاسة"), "icon": "display", "key": "graphics", "selected": graphics_mode, "options": [[tr_ui("PERFORMANCE", "الأداء"), "performance"], [tr_ui("BALANCED", "متوازن"), "balanced"], [tr_ui("QUALITY", "الجودة"), "quality"]]},
		{"title": tr_ui("Look sensitivity", "حساسية النظر"), "subtitle": tr_ui("Camera movement speed", "سرعة تحريك الكاميرا"), "icon": "interact", "key": "sensitivity", "selected": sensitivity_mode, "options": [[tr_ui("LOW", "منخفض"), "low"], [tr_ui("NORMAL", "عادي"), "normal"], [tr_ui("HIGH", "عالٍ"), "high"]]},
		{"title": tr_ui("Touch layout", "توزيع أزرار اللمس"), "subtitle": tr_ui("Choose your aiming hand", "اختر يد التصويب"), "icon": "interact", "key": "touch_layout", "selected": touch_layout, "options": [[tr_ui("AIM RIGHT", "تصويب يمين"), TouchLayout.RIGHT_AIM], [tr_ui("AIM LEFT", "تصويب يسار"), TouchLayout.LEFT_AIM]]},
		{"title": tr_ui("Haptic feedback", "الاهتزاز"), "subtitle": tr_ui("Vibration on supported devices", "اهتزاز الأجهزة المدعومة"), "icon": "haptics", "key": "haptics", "selected": haptics_enabled, "options": [[tr_ui("OFF", "متوقف"), false], [tr_ui("ON", "مفعّل"), true]]}
	]
	for i: int in range(entries.size()):
		var entry: Dictionary = entries[i]
		var col: int = i % 2
		if language == "ar":
			col = 1 - col
		var row := floori(i / 2.0)
		var x := 58.0 + col * (half + 20)
		var y := (245.0 if compact else 263.0) + row * 177.0
		_panel(_r(x, y, half, 176 if compact else 165), Color(0.06, 0.12, 0.14, 0.96), Color(0.38, 0.56, 0.54, 0.55))
		var ic_x := x + 15 if language == "en" else x + half - 50
		var copy_x := x + 63 if language == "en" else x + 18
		_texture(_r(ic_x, y + 20, 35, 35), _icon(entry.icon), AMBER)
		_label(_r(copy_x, y + 7, half - 86, 34), entry.title, 25, BRIGHT, true)
		_label(_r(copy_x, y + (38 if compact else 40), half - 86, 28), entry.subtitle, 17, MUTED)
		var opts: Array = entry.options
		var available := half - 28.0
		var slot := (available - 8.0 * (opts.size() - 1)) / opts.size()
		for j: int in range(opts.size()):
			var option: Array = opts[j]
			var visual_slot := j if language == "en" else opts.size() - 1 - j
			_selector_button(_r(x + 14 + visual_slot * (slot + 8), y + (66 if compact else 70), slot, button_h), str(option[0]), str(entry.key), option[1], entry.selected == option[1], 17 if opts.size() == 3 else 22, false)
	_settings_back_button()

func _build_audio_settings() -> void:
	_overlay_header(tr_ui("SOUND MIX", "مزيج الصوت"), tr_ui("Make the ship sound the way you want.", "تحكّم في أصوات السفينة كما ترغب."), "SETTINGS")
	var compact:=_compact_touch_targets()
	var button_h:=108.0 if compact else 86.0
	var width := _virtual.x - 116.0
	var half := (width - 20.0) * 0.5
	var levels:=[[tr_ui("MUTED","صامت"),0],["50%",50],["100%",100]]
	var entries := [
		{"title":tr_ui("Master volume","الصوت العام"),"subtitle":tr_ui("Set all game audio","اضبط كل أصوات اللعبة"),"icon":"volume","key":"volume","selected":master_volume,"options":levels},
		{"title":tr_ui("Effects & footsteps","المؤثرات والخطوات"),"subtitle":tr_ui("Combat, abilities and movement","قتال وقدرات وحركة"),"icon":"volume","key":"sfx_volume","selected":sfx_volume,"options":levels},
		{"title":tr_ui("World ambience","أصوات البيئة"),"subtitle":tr_ui("The atmosphere of each sector","أجواء كل منطقة"),"icon":"volume","key":"ambience_volume","selected":ambience_volume,"options":levels},
		{"title":tr_ui("Alerts & signals","التنبيهات والإشارات"),"subtitle":tr_ui("Warnings, radio and objectives","تحذيرات واتصال وأهداف"),"icon":"volume","key":"cue_volume","selected":cue_volume,"options":levels}
	]
	for i: int in range(entries.size()):
		var entry: Dictionary = entries[i]
		var col: int = i % 2
		if language == "ar":
			col = 1 - col
		var row := floori(i / 2.0)
		var x := 58.0 + col * (half + 20)
		var y := (245.0 if compact else 263.0) + row * 177.0
		_panel(_r(x, y, half, 176 if compact else 165), Color(0.06, 0.12, 0.14, 0.96), Color(0.38, 0.56, 0.54, 0.55))
		var ic_x := x + 15 if language == "en" else x + half - 50
		var copy_x := x + 63 if language == "en" else x + 18
		_texture(_r(ic_x, y + 20, 35, 35), _icon(entry.icon), AMBER)
		_label(_r(copy_x, y + 7, half - 86, 34), entry.title, 25, BRIGHT, true)
		_label(_r(copy_x, y + (38 if compact else 40), half - 86, 28), entry.subtitle, 17, MUTED)
		var opts: Array = entry.options
		var available := half - 28.0
		var slot := (available - 8.0 * (opts.size() - 1)) / opts.size()
		for j: int in range(opts.size()):
			var option: Array = opts[j]
			var visual_slot := j if language == "en" else opts.size() - 1 - j
			_selector_button(_r(x + 14 + visual_slot * (slot + 8), y + (66 if compact else 70), slot, button_h), str(option[0]), str(entry.key), option[1], entry.selected == option[1], 17 if opts.size() == 3 else 22, false)
	_settings_back_button()

func _build_chapter() -> void:
	# A maintenance order in front of the already-loaded real sector.
	# The open right-hand view shows the destination, not a generic stage card.
	var shade:=_texture(_bleed_rect(),FIELD_ART,Color.WHITE,null,TextureRect.STRETCH_SCALE)
	shade.flip_h=language=="ar"
	var h:=_virtual.y
	var content_width:=minf(760.0,_virtual.x*.61)
	var title_align:=HORIZONTAL_ALIGNMENT_RIGHT if language=="ar" else HORIZONTAL_ALIGNMENT_LEFT
	_color_rect(_lead(35,33,3,h-66),AMBER)
	_color_rect(_lead(39,34,content_width+30,h-68),Color(.025,.036,.047,.94))
	_texture(_lead(62,51,52,52),MARK)
	_label(_lead(125,48,content_width-62,29),tr_ui("ASTERION  /  SERVICE LOG","أستيريون  /  سجل الخدمة"),19,AMBER,true)
	_label(_lead(125,77,content_width-62,26),tr_ui("MAINTENANCE ORDER  %02d","أمر الصيانة  %02d")%_chapter_number,18,MUTED)
	_menu_rule(62,121,content_width-14)
	_label(_lead(62,137,content_width,98),_chapter_title,48,BRIGHT,true,title_align,null,true)
	var has_tip:=not _chapter_tip.is_empty()
	var body_top:=250.0
	if _chapter_number>0 and _chapter_number<=CampaignCatalog.CHAPTERS.size():
		var order:Dictionary=CampaignCatalog.CHAPTERS[_chapter_number-1]
		_label(_lead(62,231,content_width-18,49),tr_ui("TASK  /  ","المهمة  /  ")+str(order.objective_ar if language=="ar" else order.objective),23,GOLD,true,title_align,null,true)
		body_top=291.0
	var body_bottom:=458.0 if has_tip else 571.0
	var body:Label=_label(_lead(62,body_top,content_width-18,body_bottom-body_top),_chapter_body,25,BRIGHT,false,title_align,null,true)
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_hud["chapter_body"]=body
	if has_tip:
		_color_rect(_lead(62,468,content_width-18,1),Color("#52615e"))
		_hud["chapter_tip"]=_label(_lead(62,480,content_width-18,100),tr_ui("FIELD TIP  ·  ","إرشاد ميداني  ·  ")+_chapter_tip,21,TEAL,false,title_align,null,true)
	_button(_lead(62,h-122,minf(400.0,content_width-18),104),tr_ui("DEPLOY","باشر المهمة"),"chapter_begin",_chapter_number,"arrow",AMBER,true,true,true,25)

func _build_ending() -> void:
	_overlay_header(tr_ui("THE FINAL PROTOCOL", "البروتوكول الأخير"), tr_ui("One decision. Two futures.", "قرار واحد. مستقبلان."), "FINAL")
	var width := _virtual.x - 116.0
	_panel(_r(58, 265, width, 171), Color(0.04, 0.08, 0.10, 0.96), EDGE)
	_label(_r(83, 282, width - 50, 135), _ending_body, 26, BRIGHT, false, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	var half := (width - 30) * 0.5
	_panel(_r(58, 460, half, 175), Color(0.12, 0.17, 0.15, 0.94), AMBER)
	_label(_r(78, 474, half - 40, 44), tr_ui("AWAKEN THEM", "أيقظهم"), 28, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_r(78, 520, half - 40, 34), tr_ui("Release the sleepers.", "أيقظ النائمين."), 19, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_r(82, 548, half - 48, 86), tr_ui("CHOOSE", "اختر"), "ending", "awaken", "new_game", AMBER, true, true, true, 24)
	_panel(_r(58 + half + 30, 460, half, 175), Color(0.07, 0.13, 0.16, 0.94), TEAL)
	_label(_r(78 + half + 30, 474, half - 40, 44), tr_ui("QUARANTINE", "الحجر"), 28, TEAL, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_r(78 + half + 30, 520, half - 40, 34), tr_ui("Hold for signal decoding.", "انتظر فك الإشارة."), 19, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_r(82 + half + 30, 548, half - 48, 86), tr_ui("CHOOSE", "اختر"), "ending", "wait", "choice", TEAL, false, true, true, 24)

func _build_episode_offer() -> void:
	_overlay_header(tr_ui("AFTERLIGHT", "أفترلايت"), tr_ui("Arc II · The valley remembers", "القوس الثاني · يتذكر الوادي"), "11")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(0.04,0.08,0.10,0.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,29,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*0.5
	_button(_r(58,_virtual.y-168,half,94),tr_ui("ENTER ECHOLIGHT","ادخل صدى الضوء"),"afterlight_begin",null,"arrow",AMBER,true,true,true,24)
	_button(_r(58+half+30,_virtual.y-168,half,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",TEAL,false,true,true,24)

func _build_archive_review() -> void:
	_overlay_header(tr_ui("AFTERLIGHT · COMPLETE","أفترلايت · مكتمل"),tr_ui("The next signal is waiting.","الإشارة التالية في انتظارك."),"12")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(0.04,0.08,0.10,0.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	if _harbor_available:
		var each:=(width-36)/3.0
		_button(_r(58,_virtual.y-168,each,94),tr_ui("FOLLOW COORDINATES","اتبع الإحداثيات"),"harbor_begin",null,"arrow",AMBER,true,true,true,22)
		_button(_r(58+each+18,_virtual.y-168,each,94),tr_ui("RETURN TO BASIN","العودة للحوض"),"afterlight_explore",null,"interact",TEAL,false,true,true,22)
		_button(_r(58+2*(each+18),_virtual.y-168,each,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,22)
	else:
		var half:=(width-30)*0.5
		_button(_r(58,_virtual.y-168,half,94),tr_ui("RETURN TO BASIN","العودة للحوض"),"afterlight_explore",null,"interact",AMBER,true,true,true,24)
		_button(_r(58+half+30,_virtual.y-168,half,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",TEAL,false,true,true,24)

func _build_harbor_choice()->void:
	_overlay_header(tr_ui("THE TIDE LEDGER","سجل المد"),tr_ui("Repair together, or protect the reserve.","أصلحوا معاً أو احموا الاحتياط."),"14")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(0.04,0.08,0.10,0.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*.5
	for i in range(2):
		var x:=58.0+i*(half+30.0);var color:=AMBER if i==0 else TEAL
		_panel(_r(x,460,half,175),Color(0.07,0.13,0.16,0.94),color)
		_label(_r(x+20,474,half-40,44),tr_ui("SHARE BLUEPRINTS","شارك المخططات") if i==0 else tr_ui("RESERVE MATERIAL","احتفظ بالمواد"),27,color,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,34),tr_ui("Forge costs 4 less charge.","تكلفة النسج أقل بأربع شحنات.") if i==0 else tr_ui("+15 maximum integrity.","١٥ نقطة سلامة إضافية."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,548,half-48,86),tr_ui("CHOOSE","اختر"),"harbor_decision","blueprints" if i==0 else "reserve","choice",color,i==0,true,true,24)

func _build_harbor_review()->void:
	_overlay_header(tr_ui("FOLDED HARBOR · COMPLETE","المرفأ المطوي · مكتمل"),tr_ui("The ledger has a new entry.","للسجل قيد جديد."),"14")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(0.04,0.08,0.10,0.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var each:=(width-42)/4.0
	var y:=_virtual.y-168
	_button(_r(58,y,each,94),tr_ui("FOLLOW SIGNAL","اتبع الإشارة"),"meridian_begin",null,"arrow",AMBER,true,true,true,21)
	_button(_r(58+each+14,y,each,94),tr_ui("RETURN TO HARBOR","العودة للمرفأ"),"harbor_explore",null,"interact",TEAL,false,true,true,19)
	_button(_r(58+2*(each+14),y,each,94),tr_ui("RETURN TO BASIN","العودة للحوض"),"afterlight_explore",null,"interact",TEAL,false,true,true,19)
	_button(_r(58+3*(each+14),y,each,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,19)

func _build_meridian_choice()->void:
	_overlay_header(tr_ui("THE UNREVIEWED MAP","الخريطة غير المراجعة"),tr_ui("A choice beyond the archive.","اختيار يتجاوز الأرشيف."),"16")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*.5
	for i in range(2):
		var x:=58.0+i*(half+30.0);var tone:=AMBER if i==0 else TEAL
		_panel(_r(x,444,half,230),Color(.07,.13,.16,.94),tone)
		_label(_r(x+20,452,half-40,62),tr_ui("PUBLISH THE MAPS","انشر الخرائط") if i==0 else tr_ui("KEEP ONE CORRIDOR","احتفظ بممر"),27,tone,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,44),tr_ui("Prism Link costs 5 charge.","تكلفة رابط المنشور ٥ شحنات.") if i==0 else tr_ui("0.50s post-hit grace.","حماية نصف ثانية بعد الإصابة."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,576,half-48,86),tr_ui("CHOOSE","اختر"),"meridian_decision","broadcast" if i==0 else "shelter","choice",tone,i==0,true,true,24)

func _build_meridian_review()->void:
	_overlay_header(tr_ui("MERIDIAN · COMPLETE","خزانة الزوال · مكتملة"),tr_ui("The future is a question again.","المستقبل سؤال من جديد."),"16")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var each:=(width-42)/4.0
	var y:=_virtual.y-168
	_button(_r(58,y,each,94),tr_ui("FOLLOW SIGNAL","اتبع الإشارة"),"cinder_begin",null,"arrow",AMBER,true,true,true,21)
	_button(_r(58+each+14,y,each,94),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",TEAL,false,true,true,19)
	_button(_r(58+2*(each+14),y,each,94),tr_ui("RETURN TO MERIDIAN","العودة للزوال"),"meridian_explore",null,"prism",TEAL,false,true,true,19)
	_button(_r(58+3*(each+14),y,each,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,19)

func _build_cinder_choice()->void:
	_overlay_header(tr_ui("A SHARE OF THE FIRE","نصيب من النار"),tr_ui("The engine belongs to its people.","المحرك ملك لسكانه."),"18")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*.5
	for i in range(2):
		var x:=58.0+i*(half+30.0);var tone:=AMBER if i==0 else TEAL
		_panel(_r(x,444,half,230),Color(.07,.13,.16,.94),tone)
		_label(_r(x+20,452,half-40,62),tr_ui("DISTRIBUTED CADENCE","إيقاع موزّع") if i==0 else tr_ui("MOTION RESERVE","احتياطي الحركة"),27,tone,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,44),tr_ui("Anchor costs 3 fewer charge.","تكلفة المرساة أقل بثلاث شحنات.") if i==0 else tr_ui("+3 seconds of anchor hold.","ثلاث ثوانٍ إضافية للتثبيت."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,576,half-48,86),tr_ui("CHOOSE","اختر"),"cinder_decision","cadence" if i==0 else "reserve_motion","choice",tone,i==0,true,true,24)

func _build_cinder_review()->void:
	_overlay_header(tr_ui("CINDER GYRE · COMPLETE","دوامة الجمر · مكتملة"),tr_ui("No shift is uncounted now.","لا وردية خارج الحساب الآن."),"18")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var each:=(width-28)/3.0
	_button(_r(58,_virtual.y-168,each,94),tr_ui("NEXT · FOUNDRY","التالي · المسبك"),"foundry_begin",null,"foldframe",AMBER,true,true,true,21)
	_button(_r(58+each+14,_virtual.y-168,each,94),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",TEAL,false,true,true,21)
	_button(_r(58+2*(each+14),_virtual.y-168,each,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,21)


func _build_foundry_choice()->void:
	_overlay_header(tr_ui("A FORM OF YOUR OWN","شكل من اختيارك"),tr_ui("The template is not your identity.","القالب ليس هويتك."),"20")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*.5
	for i in range(2):
		var x:=58.0+i*(half+30.0);var tone:=AMBER if i==0 else TEAL
		_panel(_r(x,444,half,230),Color(.07,.13,.16,.94),tone)
		_label(_r(x+20,452,half-40,62),tr_ui("SHARE FORMS","شارك الأشكال") if i==0 else tr_ui("KEEP TEMPLATES","احفظ القوالب"),27,tone,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,44),tr_ui("Share repairs · +35 salvage.","شارك الإصلاحات · +٣٥ خردة.") if i==0 else tr_ui("Fold costs 2 fewer charge.","تكلفة الطي أقل بشحنتين."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,576,half-48,86),tr_ui("CHOOSE","اختر"),"foundry_decision","share_forms" if i==0 else "keep_templates","choice",tone,i==0,true,true,24)

func _build_foundry_review()->void:
	_overlay_header(tr_ui("ITERATION FOUNDRY · COMPLETE","مسبك التكرار · مكتمل"),tr_ui("Keep the forms people choose.","احفظ الأشكال التي يختارها الناس."),"20")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var each:=(width-28)/3.0
	_button(_r(58,_virtual.y-168,each,94),tr_ui("NEXT · ORISON","التالي · أوريسون"),"orison_begin",null,"counterpart",AMBER,true,true,true,21)
	_button(_r(58+each+14,_virtual.y-168,each,94),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",TEAL,false,true,true,21)
	_button(_r(58+2*(each+14),_virtual.y-168,each,94),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,23)

func _build_orison_choice()->void:
	_overlay_header(tr_ui("THE UNHEARD REPLY","الرد غير المسموع"),tr_ui("Who should hear the first reply?","من يسمع الرد الأول؟"),"22")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*.5
	for i in range(2):
		var x:=58.0+(i if language=="en" else 1-i)*(half+30.0);var tone:=AMBER if i==0 else TEAL
		_panel(_r(x,444,half,230),Color(.07,.13,.16,.94),tone)
		_label(_r(x+20,452,half-40,62),tr_ui("ALL VOICES","كل الأصوات") if i==0 else tr_ui("QUIET INTERVAL","فترة هادئة"),27,tone,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,44),tr_ui("Open the listening channel to the crew.","افتح قناة الاستماع للطاقم.") if i==0 else tr_ui("Allow a protected interval for reflection.","امنح فترة محمية للتأمل."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,576,half-48,86),tr_ui("CHOOSE","اختر"),"orison_decision","all_voices" if i==0 else "quiet_interval","choice",tone,i==0,true,true,24)

func _build_orison_review()->void:
	_overlay_header(tr_ui("ORISON ARRAY · COMPLETE","مصفوفة أوريسون · مكتملة"),tr_ui("A reply belongs to its listeners.","الرد ملك لمستمعيه."),"22")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,207),Color(.04,.08,.10,.96),EDGE)
	_label(_r(83,282,width-50,173),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var each:=(width-18)/2.0
	if _orison_synthesis_ready:
		each=(width-36)/3.0
		_button(_r(58,_virtual.y-168,each,108),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",TEAL,false,true,true,22)
		_button(_r(58+each+18,_virtual.y-168,each,108),tr_ui("EMPTY SIGNATURE","التوقيع الفارغ"),"synthesis",null,"archive",AMBER,true,true,true,22)
		_button(_r(58+2*(each+18),_virtual.y-168,each,108),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,22)
	else:
		_button(_r(58,_virtual.y-168,each,108),tr_ui("EXPEDITIONS","رحلات الاستكشاف"),"expeditions_menu",null,"interact",AMBER,true,true,true,23)
		_button(_r(58+each+18,_virtual.y-168,each,108),tr_ui("RETURN TO TITLE","العودة للقائمة"),"chapter_begin",null,"back",MUTED,false,true,true,23)

## The assembled ledger is unlocked only by the real campaign record set.
## A 12th empty field is the visual payoff, not an extra currency or power.
func _build_synthesis()->void:
	_overlay_header(str(_synthesis.get("title","")),str(_synthesis.get("subtitle","")),"12")
	var width:=_virtual.x-116.0
	var marks:Array=_synthesis.get("marks",[])
	var tile_w:=(width-50)/6.0
	for i in range(12):
		var row:=int(i/6);var col:=i%6
		var x:=58.0+float(col if language=="en" else 5-col)*(tile_w+10.0)
		var y:=251.0+row*65.0
		var empty:=i==11
		var tone:=AMBER if empty else TEAL
		var tile:=_panel(_r(x,y,tile_w,58),Color(.08,.12,.13,.96) if empty else Color(.04,.09,.11,.95),tone,5)
		tile.name="WitnessSlot_%02d"%(i+1)
		_label(_r(7,3,30,52),"%02d"%(i+1),15,tone,true,HORIZONTAL_ALIGNMENT_CENTER,tile,false,true)
		_label(_r(36,3,tile_w-43,52),tr_ui("UNASSIGNED","فارغ") if empty else str(marks[i]) if i<marks.size() else "",18,tone,true,HORIZONTAL_ALIGNMENT_CENTER,tile)
		# No strobing or locked controls. The assembled ledger gently reveals
		# its 11 filled fields, then the final blank, unless motion is reduced.
		if not reduced_motion:
			tile.modulate.a=.26
			var reveal_tween:=tile.create_tween();reveal_tween.tween_interval(float(i)*.042);reveal_tween.tween_property(tile,"modulate:a",1.0,.26).set_trans(Tween.TRANS_SINE)
	var panel_y:=387.0
	var conclusion:=_panel(_r(58,panel_y,width,221),Color(.045,.09,.12,.97),EDGE,8)
	conclusion.name="SynthesisConclusion"
	_label(_r(24,12,width-48,151),str(_synthesis.get("reveal","")),24,BRIGHT,false,-1,conclusion,true)
	_color_rect(_r(25,169,width-50,1),EDGE,conclusion)
	_label(_r(24,174,width-48,39),str(_synthesis.get("choice","")),20,AMBER,true,-1,conclusion,true)
	if not reduced_motion:
		conclusion.modulate.a=.26
		var conclusion_tween:=conclusion.create_tween();conclusion_tween.tween_interval(.72);conclusion_tween.tween_property(conclusion,"modulate:a",1.0,.38).set_trans(Tween.TRANS_SINE)
	if not _synthesis.get("traces",[]).is_empty():
		_button(_r(58,_virtual.y-110,350,104),tr_ui("TRACE THE CONNECTIONS","تتبّع الروابط"),"synthesis_trace",null,"archive",TEAL,true,true,true,22)
	_button(_r(_virtual.x-322,_virtual.y-110,264,104),tr_ui("RETURN","رجوع"),"synthesis_back",null,"back",AMBER,false,true,true,22)

## This is a read-only retrospect, not an automatic revelation of
## missed old records. Each page pairs an earned afterword with the
## earlier artifact only when the real archive says it was collected.
func _build_synthesis_trace()->void:
	var rows:Array=_synthesis.get("traces",[])
	if rows.is_empty():return
	_synthesis_trace_index=clampi(_synthesis_trace_index,0,rows.size()-1)
	var trace:Dictionary=rows[_synthesis_trace_index]
	_overlay_header(tr_ui("TRACE %02d / %02d","الرابط %02d / %02d")%[_synthesis_trace_index+1,rows.size()],str(trace.sector)+"  ·  "+str(trace.mark),"LOG")
	var width:=_virtual.x-116.0
	var half:=(width-26.0)*.5
	for i in range(2):
		var old:=i==0
		var x:=58.0+float(i if language=="en" else 1-i)*(half+26.0)
		var tone:=MUTED if old and not bool(trace.anchor_recovered) else (TEAL if old else AMBER)
		_panel(_r(x,251,half,335),Color(.045,.09,.12,.97),tone,8)
		_label(_r(x+22,264,half-44,38),(tr_ui("ALSO THEN","أثر سابق آخر") if trace.get("supporting",false) else tr_ui("THEN","حينها")) if old else tr_ui("AFTER THE REPLY","بعد الرد"),19,tone,true)
		_label(_r(x+22,308,half-44,59),str(trace.old_title) if old else str(trace.new_title),27,BRIGHT,true,-1,null,true)
		_color_rect(_r(x+22,372,half-44,1),EDGE)
		_label(_r(x+22,384,half-44,188),str(trace.old_body) if old else str(trace.new_body),22,MUTED,false,-1,null,true)
	_color_rect(_r(58+half+5,405,16,2),TEAL)
	_button(_r(58,_virtual.y-110,178,104),tr_ui("PREV","السابق"),"synthesis_trace_step",-1,"",TEAL,false,_synthesis_trace_index>0,true,22)
	_label(_r(244,_virtual.y-100,106,84),"%02d / %02d"%[_synthesis_trace_index+1,rows.size()],22,TEAL,true,HORIZONTAL_ALIGNMENT_CENTER,null,false,true)
	_button(_r(358,_virtual.y-110,178,104),tr_ui("NEXT","التالي"),"synthesis_trace_step",1,"",TEAL,false,_synthesis_trace_index<rows.size()-1,true,22)
	_button(_r(_virtual.x-362,_virtual.y-110,304,104),tr_ui("BACK TO LEDGER","العودة للسجل"),"synthesis_trace_back",null,"back",AMBER,true,true,true,21)

func _build_archive_choice() -> void:
	_overlay_header(tr_ui("THE WITNESS RECORD","سجل الشاهد"),tr_ui("Two ways to preserve a truth.","طريقان لحفظ الحقيقة."),"12")
	var width:=_virtual.x-116.0
	_panel(_r(58,265,width,171),Color(0.04,0.08,0.10,0.96),EDGE)
	_label(_r(83,282,width-50,135),_ending_body,26,BRIGHT,false,HORIZONTAL_ALIGNMENT_CENTER,null,true)
	var half:=(width-30)*0.5
	for i in range(2):
		var x:=58.0+i*(half+30.0)
		var accent:=AMBER if i==0 else TEAL
		_panel(_r(x,460,half,175),Color(0.07,0.13,0.16,0.94),accent)
		_label(_r(x+20,474,half-40,44),tr_ui("TRANSMIT","ابث السجل") if i==0 else tr_ui("PRESERVE","احفظ السجل"),28,accent,true,HORIZONTAL_ALIGNMENT_CENTER)
		_label(_r(x+20,520,half-40,34),tr_ui("Charge regeneration +10%.","تجدد الشحنة +١٠٪.") if i==0 else tr_ui("Shield duration +1.25s.","مدة الدرع +١٫٢٥ ث."),19,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_r(x+24,548,half-48,86),tr_ui("CHOOSE","اختر"),"archive_decision","transmit" if i==0 else "preserve","choice",accent,i==0,true,true,24)

func _shop_icon(id: String) -> String:
	match id:
		"armor":
			return "health"
		"conductor":
			return "pulse"
		"shield":
			return "shield"
		"cannon":
			return "attack"
		"chronometer":
			return "slow"
		"meteor":
			return "meteor"
		"battery":
			return "energy"
		"repair":
			return "health"
		"collector":
			return "magnet"
	return "scrap"

func _build_shop() -> void:
	_overlay_header(tr_ui("THE WORKSHOP", "الورشة"), (tr_ui("Expedition funds and upgrades are for this run only.", "أموال وترقيات الاستكشاف لهذه الجولة فقط.") if _expedition_active else tr_ui("Recovered alloys. Rebuilt abilities. Make the spark stronger.", "سبائك مستعادة وقدرات مطوّرة. قوّ شرارتك.")), "WORKSHOP")
	var compact:=_compact_touch_targets()
	var button_h:=108.0 if compact else 86.0
	var footer_y:=_virtual.y-button_h-16
	var coin_w := 220.0
	_panel(_r(_virtual.x - coin_w - 54, 50, coin_w, 69), Color(0.10, 0.18, 0.19, 0.96), AMBER)
	_texture(_r(_virtual.x - coin_w - 37, 66, 35, 35), _icon("scrap"), AMBER)
	_label(_r(_virtual.x - coin_w + 4, 57, coin_w - 80, 56), str(_shop_scrap), 30, GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT, null, false, true)
	var width := _virtual.x - 116.0
	var half := (width - 20.0) * 0.5
	var page_items := _shop_items.slice(_shop_page * 6, mini(_shop_page * 6 + 6, _shop_items.size()))
	for i: int in range(page_items.size()):
		if not page_items[i] is Dictionary:
			continue
		var item: Dictionary = page_items[i]
		var id := str(item.get("id", ""))
		var cost := int(item.get("cost", 0))
		var lv := int(item.get("level", 0))
		var limit := int(item.get("limit", -1))
		var maxed := bool(item.get("maxed", false)) or (limit >= 0 and lv >= limit)
		var enabled := cost >= 0 and _shop_scrap >= cost and not maxed
		var column := i % 2
		var row := floori(i / 2.0)
		var x := 58.0 + column * (half + 20.0)
		var y := (246.0 if compact else 266.0) + row * 119.0
		_panel(_r(x, y, half, 109), Color(0.055, 0.117, 0.145, 0.96), Color(0.38, 0.56, 0.54, 0.52))
		_panel(_r(x + 11, y + 19, 66, 73), Color(0.10, 0.19, 0.20, 0.94), EDGE)
		_texture(_r(x + 27, y + 37, 34, 34), _icon(_shop_icon(id)), AMBER)
		var copy_w := half - 252.0
		_label(_r(x + 92, y + 6, copy_w, 39), str(item.get("title", id.capitalize())), 24, BRIGHT, true)
		_label(_r(x + 92, y + 42, copy_w, 47), str(item.get("description", "")), 17, MUTED, false, -1, null, true)
		_label(_r(x + 92, y + 85, copy_w, 20), tr_ui("LEVEL ", "المستوى ") + str(lv) + (" / %d" % limit if limit >= 0 else ""), 14, TEAL, true)
		var caption := tr_ui("MAX", "مكتمل") if maxed else "%d" % cost
		var purchase := _button(_r(x + half - 152, y + (2 if compact else 13), 137, button_h), caption, "buy", id, "scrap" if enabled else "lock", AMBER, enabled, enabled, true, 23)
		purchase.accessibility_name = tr_ui("Upgrade ", "طوّر ") + str(item.get("title", id.capitalize()))
		purchase.accessibility_description = tr_ui("Maximum upgrade level", "بلغ المستوى الأقصى") if maxed else tr_ui("Cost: ", "التكلفة: ") + caption + tr_ui(" scrap", " خردة")
	var lore_count := int(_data.get("lore_count", 0))
	var archive := tr_ui("ARCHIVE  /  %d ECHOES", "الأرشيف  /  %d أصداء") % lore_count if lore_count > 0 else tr_ui("UPGRADES  /  spend reclaimed scrap", "الترقيات  /  استخدم الخردة المستعادة")
	_label(_r(60, _virtual.y - 70, 440 if compact else 470, 45), archive, 17, MUTED, false)
	if _shop_items.size() > 6:
		_button(_r(_virtual.x / 2 - 128, footer_y, 120, button_h), tr_ui("PREV", "السابق"), "shop_prev", null, "", EDGE, false, _shop_page > 0, true, 18)
		_button(_r(_virtual.x / 2 + 8, footer_y, 120, button_h), tr_ui("NEXT", "التالي"), "shop_next", null, "", EDGE, false, (_shop_page + 1) * 6 < _shop_items.size(), true, 18)
	_button(_r(_virtual.x - 268, footer_y, 210, button_h), tr_ui("RETURN", "رجوع"), "resume", null, "back", AMBER, false, true, true, 22)

func _bar(rect: Rect2, col: Color, parent: Control = null) -> ProgressBar:
	var p := ProgressBar.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.show_percentage = false
	p.min_value = 0
	p.max_value = 100
	var bg_style := _box_style(Color(0.08, 0.15, 0.17, 0.9), Color(0.24, 0.35, 0.36, 0.9), 3, 1, 0)
	var fill_style := _box_style(col, col.lightened(0.1), 3, 0, 0)
	for style: StyleBoxFlat in [bg_style, fill_style]:
		style.content_margin_top = 0
		style.content_margin_bottom = 0
	p.add_theme_stylebox_override("background", bg_style)
	p.add_theme_stylebox_override("fill", fill_style)
	(parent if parent != null else _frame).add_child(p)
	_place(p, rect)
	return p

func _ability(rect: Rect2, name: String, label: String, icon_name: String, accent: Color, primary := false, small := false) -> void:
	var b := _button(rect, "", name, null, "", accent, primary, true, true, 16, 24)
	if touch_enabled:
		for state_name in ["normal","hover","pressed","disabled"]:
			var style:=b.get_theme_stylebox(state_name) as StyleBoxFlat
			if style:
				style.set_corner_radius_all(19 if primary else 24)
				style.set_expand_margin_all(-5.0)

	b.tooltip_text = label
	b.accessibility_name = label
	var dial := CooldownDial.new()
	dial.compact_render=graphics_mode=="performance"
	if dial.compact_render:dial.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.ready_color = INK if primary else accent
	b.add_child(dial)
	var ring_size := minf(b.size.x - 14.0, b.size.y - 45.0)
	_place(dial, _r((b.size.x - ring_size) * 0.5, 5, ring_size, ring_size))
	var icon_s := 33.0 if small and touch_enabled and b.size.x>=108 else (25.0 if small else 34.0)
	var icon := _texture(_r((b.size.x - icon_s) * 0.5, 16.0 if small else 18.0, icon_s, icon_s), _icon(icon_name), INK if primary else accent, b)
	var caption_size := 14 if language == "ar" and small else 16 if language == "ar" else 15 if small else 18
	var caption_h := 19.0 if small else 22.0
	var caption := _label(_r(4, b.size.y - caption_h - (26.0 if touch_enabled else 21.0), b.size.x - 8, caption_h), label, caption_size, INK if primary else BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, b)
	var status := _label(_r(3, b.size.y - (25.0 if touch_enabled else 20.0), b.size.x - 6, 18), "", 11 if language == "ar" else 13, INK if primary else MUTED, true, HORIZONTAL_ALIGNMENT_CENTER, b)
	_abilities[name] = {"button": b, "dial": dial, "status": status, "label": label, "primary": primary, "caption": caption, "icon": icon, "accent": accent}

func _is_unlocked(name: String) -> bool:
	if name == "lamp":
		return _last_lamp_available
	if name in ["pulse","shield","plasma","slow", "meteor", "thread", "forge", "prism","inertia","foldframe","counterpart"]:
		return bool(_last_unlocks.get(name, false))
	return bool(_last_unlocks.get(name, true))

func _build_game() -> void:
	var w := _virtual.x
	var h := _virtual.y
	var x := 24.0
	var y := 24.0
	_panel(_r(x, y, 302, 105), Color(0.035, 0.072, 0.088, 0.85), Color(0.40, 0.59, 0.56, 0.55))
	_color_rect(_r(x, y + 1, 3, 103), AMBER)
	_texture(_r(x + 13, y + 11, 25, 25), _icon("health"), RED)
	_label(_r(x + 44, y + 7, 124, 30), tr_ui("INTEGRITY", "سلامة الهيكل"), 17, MUTED, true)
	_hud["hp_text"] = _label(_r(x + 173, y + 7, 115, 30), "100/100", 20, BRIGHT, true, HORIZONTAL_ALIGNMENT_RIGHT, null, false, true)
	_hud["hp"] = _bar(_r(x + 44, y + 38, 244, 11), RED)
	_texture(_r(x + 13, y + 57, 25, 25), _icon("energy"), TEAL)
	_label(_r(x + 44, y + 53, 124, 27), tr_ui("CHARGE", "الشحنة"), 17, MUTED, true)
	_hud["energy_text"] = _label(_r(x + 173, y + 51, 115, 29), "100/100", 18, BRIGHT, true, HORIZONTAL_ALIGNMENT_RIGHT, null, false, true)
	_hud["energy"] = _bar(_r(x + 44, y + 84, 244, 10), TEAL)
	var radio := _panel(_r(x, y + 110, 343, 137), Color(0.025, 0.068, 0.09, 0.91), Color(0.45, 0.70, 0.64, 0.57), 7)
	_color_rect(_r(2, 2, 3, 133), TEAL, radio)
	_hud["radio_panel"] = radio
	var rtl:=language=="ar"
	_hud["radio_speaker"] = _label(_r(77 if rtl else 13, 5, 252, 29), "", 16, TEAL, true, -1, radio)
	_hud["radio_page"] = _label(_r(13 if rtl else 263,5,66,29),"",15,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER,radio,false,true)
	_hud["radio_line"] = _label(_r(13, 32, 316, 96), "", 20, BRIGHT, false, -1, radio, true)
	_radio_page_key=""
	radio.hide()
	var mid := w * 0.5
	var ow := minf(484.0, w - 710.0)
	var obj_x := mid - ow / 2.0
	_panel(_r(obj_x, y, ow, 100), Color(0.036, 0.078, 0.096, 0.91), Color(0.43, 0.65, 0.60, 0.6))
	_color_rect(_r(obj_x, y, 26, 2), AMBER)
	_color_rect(_r(obj_x+ow-26,y,26,2),AMBER)
	_hud["chapter"] = _label(_r(obj_x + 14, y + 3, ow - 28, 24), "CH. 01", 16, AMBER, true, HORIZONTAL_ALIGNMENT_CENTER)
	_hud["objective"] = _label(_r(obj_x + 10, y + 26, ow - 20, 43), "", 20, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	_hud["progress"] = _bar(_r(obj_x + 15, y + 79, ow - 91, 6), AMBER)
	_hud["progress_text"] = _label(_r(obj_x + ow - 72, y + 69, 59, 28), "0/3", 15, GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT, null, false, true)
	_panel(_r(obj_x, y + 103, ow, 31), Color(0.035, 0.078, 0.096, 0.86), Color(0.43, 0.65, 0.60, 0.46), 5)
	_hud["sector"] = _label(_r(obj_x + 37, y + 104, ow - 44, 27), "", 17, MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	var nav := NavigationCue.new()
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(nav)
	_place(nav, _r(obj_x + 6, y + 104, 29, 29))
	_hud["nav"] = nav
	nav.hide()
	# Right-hand information and buttons are compact, high contrast, and spatially separated.
	var nav_guard := touch_enabled and _safe_rect.size.x < _viewport_size.x - 1.0
	var utility_w := 108.0 if nav_guard else 88.0
	var utility_h := 108.0 if nav_guard else 86.0
	var utility_x := w - 24.0 - utility_w
	var utility_gap := utility_h + 11.0
	var coin_x := utility_x - 170.0
	_panel(_r(coin_x, y, 166, 78), Color(0.035, 0.075, 0.095, 0.87), Color(0.40, 0.59, 0.56, 0.55))
	_texture(_r(coin_x + 12, y + 20, 35, 35), _icon("scrap"), GOLD)
	_label(_r(coin_x + 52, y + 4, 100, 28), (tr_ui("RUN SCRAP", "خردة الجولة") if _expedition_active else tr_ui("SCRAP", "الخردة")), 16, MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_hud["scrap"] = _label(_r(coin_x + 49, y + 31, 105, 38), "0", 30, GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT, null, false, true)
	var pause := _button(_r(utility_x, y, utility_w, utility_h), "", "pause", null, "", MUTED, false, true, true, 20, 16)
	_texture(_r((utility_w - 30.0) * 0.5, (utility_h - 35.0) * 0.5, 30, 35), _icon("pause"), TEAL, pause)
	pause.tooltip_text = tr_ui("Pause", "إيقاف")
	pause.accessibility_name = pause.tooltip_text
	var shop := _button(_r(coin_x, y + utility_gap, 166, utility_h), "", "shop", null, "", TEAL, false, true, true, 17, 8)
	_texture(_r(13, (utility_h - 31.0) * 0.5, 31, 31), _icon("shop"), TEAL, shop)
	_label(_r(49, 7, 108, utility_h - 14.0), tr_ui("WORKSHOP", "الورشة"), 17, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, shop)
	shop.tooltip_text = tr_ui("Open workshop", "افتح الورشة")
	shop.accessibility_name = shop.tooltip_text
	var camera_button := _button(_r(utility_x, y + utility_gap, utility_w, utility_h), "", "camera", null, "", TEAL, false, true, true, 17, 12)
	_hud["camera_button"] = camera_button
	_texture(_r((utility_w - 28.0) * 0.5, 11, 28, 28), _icon("camera"), TEAL, camera_button)
	_hud["camera_mode"] = _label(_r(5, 42, utility_w - 10.0, 21), camera_mode.to_upper(), 17, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, camera_button, false, true)
	_hud["camera_hint"] = _label(_r(5, 63, utility_w - 10.0, 18), tr_ui("SWITCH", "بدّل") if touch_enabled else "V · SWITCH", 12, MUTED, true, HORIZONTAL_ALIGNMENT_CENTER, camera_button)
	_hud["camera_progress"] = _bar(_r(13, utility_h - 6.0, utility_w - 26.0, 3), TEAL, camera_button)
	_hud["camera_progress"].max_value = 1.0
	_hud["camera_progress"].hide()
	# Boss telemetry appears only while a named boss has positive health.
	var boss := _panel(_r(mid - 226, y + 155, 452, 70), Color(0.09, 0.06, 0.065, 0.94), Color(0.83, 0.38, 0.29, 0.77))
	_hud["boss"] = boss
	_hud["boss_name"] = _label(_r(14, 5, 424, 30), "", 21, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, boss)
	_hud["boss_bar"] = _bar(_r(13, 44, 426, 10), RED, boss)
	boss.hide()
	var cross := Reticle.new()
	cross.style=reticle_style
	cross.compact_render=graphics_mode=="performance"
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(cross)
	var aim_center:=(_viewport_size * 0.5 - _frame.position) / _scale
	_place(cross, _r(aim_center.x - 19, aim_center.y - 19, 38, 38))
	_hud["crosshair"] = cross
	var target := _panel(_r(aim_center.x + 27, aim_center.y - 29, 219, 59), Color(0.025, 0.064, 0.076, 0.86), Color(0.55, 0.70, 0.65, 0.52), 5)
	_hud["target_panel"] = target
	_hud["target_name"] = _label(_r(10, 4, 199, 29), "", 17, BRIGHT, true, -1, target)
	_hud["target_bar"] = _bar(_r(12, 39, 195, 8), AMBER, target)
	target.hide()
	var prompt_height:=110.0 if touch_enabled else 86.0
	var prompt := _button(_r(mid - 206, h - (200.0 if touch_enabled else 218.0), 412, prompt_height), "", "interact", null, "", TEAL, false, true, true, 23, 10)
	_hud["prompt_button"] = prompt
	_hud["prompt_icon"] = _texture(_r(20,(prompt_height-35.0)*.5,35,35), _icon("interact"), TEAL, prompt)
	_hud["prompt_label"] = _label(_r(63, 7, 339, prompt_height-14), "", 22, BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER, prompt, true)
	prompt.hide()
	var toast := _panel(_r(mid - 225, h - (78.0 if touch_enabled else 288.0), 450, 54), Color(0.034, 0.087, 0.10, 0.89), Color(0.45, 0.73, 0.66, 0.55))
	_hud["status_panel"] = toast
	_hud["status"] = _label(_r(10, 5, 430, 44), "", 18, TEAL, false, HORIZONTAL_ALIGNMENT_CENTER, toast, true)
	toast.hide()
	if touch_enabled:
		var move := MoveGuide.new()
		move.compact_render=graphics_mode=="performance"
		move.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.add_child(move)
		_place(move, _touch_rect(34, h - 198, 172, 172))
		move.set_move(_touch_move)
		_hud["move_guide"] = move
		_label(_touch_rect(34, h - 41, 172, 29), tr_ui("MOVE", "تحرك"), 14, MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
		# The visible card is the hit target. 110 virtual units retain at least
		# 135 physical px on the measured A13 safe-area configurations.
		# Utilities have one stable vertical stack; sector-specific powers do
		# not duplicate each other or steal the joystick.
		var uy:=h-130.0
		_ability(_touch_rect(w-256,h-134,110,110),"sprint",tr_ui("DASH","اندفاع"),"sprint",TEAL,false,true)
		if _is_unlocked("lamp"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"lamp",tr_ui("LAMP","مصباح"),"lamp",TEAL,false,true)
		if _is_unlocked("forge"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"forge",tr_ui("FORGE","نسج"),"forge",Color("#9ce0b1"),false,true)
		elif _is_unlocked("prism"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"prism",tr_ui("PRISM","منشور"),"prism",Color("#e2c7f7"),false,true)
		elif _is_unlocked("inertia"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"inertia",tr_ui("ANCHOR","مرساة"),"inertia",Color("#f2b966"),false,true)
		elif _is_unlocked("counterpart"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"counterpart",tr_ui("RECORD","سجّل"),"counterpart",Color("#66e5db"),false,true)
		elif _is_unlocked("foldframe"):
			uy-=120.0
			_ability(_touch_rect(215,uy,110,110),"foldframe",tr_ui("FOLD","اطوِ"),"foldframe",Color("#7fd8b5"),false,true)
		_ability(_touch_rect(w-137,h-150,112,116),"attack",tr_ui("STRIKE","اضرب"),"attack",AMBER,true)
		if _is_unlocked("pulse"):
			_ability(_touch_rect(w-137,h-272,110,110),"power_next",tr_ui("MODULE","وحدة"),"switch",TEAL,false,true)
		_ability(_touch_rect(w-256,h-257,110,110),"flight",tr_ui("FLIGHT","طيران"),"flight",Color("#ffce85"),false,true)
	else:
		# Mouse/keyboard mode does not leave oversized touch controls on the screen.
		var desktop_names := ["attack", "flight"]
		if _is_unlocked("pulse"):desktop_names.append("power_next")
		if _is_unlocked("lamp"):
			desktop_names.append("lamp")
		if _is_unlocked("forge"):
			desktop_names.append("forge")
		if _is_unlocked("prism"):
			desktop_names.append("prism")
		if _is_unlocked("inertia"):
			desktop_names.append("inertia")
		if _is_unlocked("counterpart"):
			desktop_names.append("counterpart")
		elif _is_unlocked("foldframe"):
			desktop_names.append("foldframe")
		var start_x := w - 24.0 - desktop_names.size() * 84.0
		for i: int in range(desktop_names.size()):
			var id: String = desktop_names[i]
			var label_text := _ability_name(id)
			_ability(_r(start_x + i * 84.0, h - 115, 76, 89), id, label_text, _ability_icon(id), AMBER if id == "attack" else TEAL, id == "attack", true)

func _ability_name(id: String) -> String:
	match id:
		"forge": return tr_ui("FORGE","نسج")
		"prism": return tr_ui("PRISM","منشور")
		"inertia": return tr_ui("ANCHOR","مرساة")
		"foldframe":return tr_ui("FOLD","اطوِ")
		"counterpart":return tr_ui("RECORD","سجّل")
		"plasma": return tr_ui("PLASMA","بلازما")
		"flight": return tr_ui("FLIGHT","طيران")
		"power_next": return tr_ui("MODULE","وحدة")
		"arc": return tr_ui("STRIKE","اضرب")
		"thread": return tr_ui("THREAD", "الصدى")
		"attack": return tr_ui("STRIKE", "اضرب")
		"pulse": return tr_ui("COMPRESS", "ضغط")
		"shield": return tr_ui("DEFLECT", "عزل")
		"slow": return tr_ui("JAM", "تعطيل")
		"meteor": return tr_ui("CASCADE", "تتابع")
		"lamp": return tr_ui("LAMP", "مصباح")
	return tr_ui("DASH", "اندفاع")

func _ability_icon(id: String) -> String:
	return {"arc":"attack","power_next":"switch"}.get(id,id)

func _set_label(key: String, value: String) -> void:
	if _hud.has(key) and is_instance_valid(_hud[key]):
		var l: Label = _hud[key]
		if l.text != value:
			_fit_label(l, value)

func _set_bar(key: String, value: float, maximum: float) -> void:
	if _hud.has(key) and is_instance_valid(_hud[key]):
		var p: ProgressBar = _hud[key]
		var new_max := maxf(1.0, maximum)
		if not is_equal_approx(p.max_value, new_max):
			p.max_value = new_max
		var new_value := clampf(value, 0.0, p.max_value)
		if not is_equal_approx(p.value, new_value):
			p.value = new_value

## Paginate long bilingual captions instead of shrinking them below the
## authored 20-unit body font. Full raw dialogue remains in Main and archive.
func _radio_page_fits(text:String,font:Font,rect:Rect2,size:int)->bool:
	var measured:=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,size)
	return measured.x<=rect.size.x+.5 and measured.y<=rect.size.y-5.0

func _radio_words(text:String,font:Font,rect:Rect2,size:int)->PackedStringArray:
	var pages:=PackedStringArray();var current:=""
	for word in text.replace("\n"," ").split(" ",false):
		var proposed:=word if current.is_empty() else current+" "+word
		if not current.is_empty() and not _radio_page_fits(proposed,font,rect,size):pages.append(current);current=word
		else:current=proposed
	if not current.is_empty():pages.append(current)
	return pages

func _paginate_radio(text:String)->PackedStringArray:
	if text.strip_edges().is_empty():return PackedStringArray()
	var l:Label=_hud["radio_line"]
	var rect:Rect2=l.get_meta("layout_rect");var font:=_text_font(text,false);var size:int=int(l.get_meta("preferred_font_size"))
	var greedy:=_radio_words(text,font,rect,size)
	if greedy.size()<2:return greedy
	# Prefer a sentence or clause boundary when it needs no extra page.
	var clauses:=PackedStringArray();var clause:=""
	for word in text.replace("\n"," ").split(" ",false):
		clause=word if clause.is_empty() else clause+" "+word
		if word.ends_with(".") or word.ends_with("?") or word.ends_with("!") or word.ends_with(";") or word.ends_with(":" ) or word.ends_with("؟") or word.ends_with("؛"):
			clauses.append(clause);clause=""
	if not clause.is_empty():clauses.append(clause)
	var pages:=PackedStringArray();var current:=""
	for phrase in clauses:
		var proposed:=phrase if current.is_empty() else current+" "+phrase
		if _radio_page_fits(proposed,font,rect,size):current=proposed;continue
		if not current.is_empty():pages.append(current);current=""
		var pieces:=_radio_words(phrase,font,rect,size)
		for i in pieces.size():
			if i==pieces.size()-1:current=pieces[i]
			else:pages.append(pieces[i])
	if not current.is_empty():pages.append(current)
	return pages if pages.size()<=greedy.size() else greedy

func _refresh_radio_pages(text:String)->void:
	if not _hud.has("radio_page"):return
	var key:=language+"|"+text
	if key!=_radio_page_key:
		_radio_page_key=key;_radio_pages=_paginate_radio(text)
	var count:=_radio_pages.size()
	if count==0:
		_set_label("radio_line","");_set_label("radio_page","");return
	var total:=maxf(.001,float(_data.get("radio_total",0.0)))
	var remaining:float=float(_data.get("radio_remaining",total))
	var fraction:=clampf((total-remaining)/total,0.0,.99999)
	var index:=mini(count-1,int(float(count)*fraction))
	_set_label("radio_line",_radio_pages[index]);_set_label("radio_page","%02d/%02d"%[index+1,count] if count>1 else "")

func _refresh_hud() -> void:
	if _hud.is_empty():
		return
	var hp := float(_data.get("hp", 100))
	var max_hp := maxf(1, float(_data.get("max_hp", 100)))
	var energy := float(_data.get("energy", 100))
	var max_energy := maxf(1, float(_data.get("max_energy", 100)))
	_set_bar("hp", hp, max_hp)
	_set_bar("energy", energy, max_energy)
	_set_label("hp_text", "%d / %d" % [ceili(hp), ceili(max_hp)])
	_set_label("energy_text", "%d / %d" % [ceili(energy), ceili(max_energy)])
	var radio_line := str(_data.get("radio_line", ""))
	var speaker := str(_data.get("radio_speaker", ""))
	_hud["radio_panel"].visible = not radio_line.strip_edges().is_empty()
	_set_label("radio_speaker", speaker if not speaker.is_empty() else tr_ui("RADIO TRANSMISSION", "إرسال لاسلكي"))
	_refresh_radio_pages(radio_line)
	_set_label("scrap", str(int(_data.get("scrap", 0))))
	var live_camera := str(_data.get("camera", camera_mode)).to_lower()
	if live_camera in ["fpp", "tpp"]:
		camera_mode = live_camera
	_set_label("camera_mode", camera_mode.to_upper())
	var cross:Variant=_hud.get("crosshair")
	if is_instance_valid(cross):cross.set_facing(float(_data.get("camera_yaw",0.0)))
	var transition := clampf(float(_data.get("camera_transition", 1.0)), 0.0, 1.0)
	var moving := transition > 0.005 and transition < 0.995
	var cam_progress: ProgressBar = _hud["camera_progress"]
	cam_progress.visible = moving
	cam_progress.value = transition
	var camera_hint := "…" if moving else (tr_ui("SWITCH", "بدّل") if touch_enabled else "V · SWITCH")
	_set_label("camera_hint", camera_hint)
	var cam_button: Button = _hud["camera_button"]
	var camera_accessible:=tr_ui("Switch camera · ", "بدّل الكاميرا · ") + camera_mode.to_upper()
	if cam_button.accessibility_name!=camera_accessible:cam_button.accessibility_name=camera_accessible
	if cam_button.tooltip_text!=camera_accessible:cam_button.tooltip_text=camera_accessible
	var title := str(_data.get("chapter_title", ""))
	var chapter := int(_data.get("chapter", 1))
	var caption := tr_ui("CH. ", "الفصل ") + ("%02d" % chapter)
	if not title.is_empty():
		caption += "  /  " + title
	_set_label("chapter", caption)
	var objective := str(_data.get("objective", tr_ui("Explore the sector", "استكشف المنطقة")))
	_set_label("objective", objective)
	var done := int(_data.get("objective_done", 0))
	var total := maxi(0, int(_data.get("objective_total", 0)))
	_hud["progress"].visible = total > 0
	_hud["progress_text"].visible = total > 0 or done > 0
	_set_bar("progress", done if total > 0 else 0, total)
	_set_label("progress_text", "%d/%d" % [done, total] if total > 0 else (tr_ui("%d pts", "%d ن") % done if done > 0 else ""))
	var sector := str(_data.get("sector", ""))
	var waypoint := str(_data.get("waypoint_label", ""))
	var distance := float(_data.get("waypoint_distance", -1.0))
	var nav: NavigationCue = _hud["nav"]
	nav.visible = not waypoint.is_empty() and distance >= 0.0
	if nav.visible:
		nav.update_bearing(float(_data.get("waypoint_bearing", 0.0)))
		_set_label("sector", "%s  /  %s  •  %d%s" % [sector, waypoint, roundi(distance), tr_ui("m", "م")])
	else:
		_set_label("sector", sector)
	var prompt := str(_data.get("prompt", ""))
	var prompt_button: Button = _hud["prompt_button"]
	prompt_button.visible = not prompt.is_empty()
	if prompt_button.tooltip_text!=prompt:prompt_button.tooltip_text=prompt
	if prompt_button.accessibility_name!=prompt:prompt_button.accessibility_name=prompt
	_set_label("prompt_label", prompt if touch_enabled else ("E  •  " + prompt if not prompt.is_empty() else ""))
	var status := str(_data.get("status", ""))
	_hud["status_panel"].visible = not status.is_empty()
	_set_label("status", status)
	var boss_hp := float(_data.get("boss_hp", 0.0))
	var boss_name := str(_data.get("boss_name", ""))
	_hud["boss"].visible = boss_hp > 0.0 and not boss_name.is_empty()
	_set_label("boss_name", boss_name)
	_set_bar("boss_bar", boss_hp, float(_data.get("boss_max_hp", 100.0)))
	var target_name := str(_data.get("target_name", ""))
	var target_hp := float(_data.get("target_hp", 0.0))
	var target_max := float(_data.get("target_max_hp", 0.0))
	_hud["target_panel"].visible = not target_name.is_empty() and target_hp > 0.0 and target_max > 0.0
	_set_label("target_name", target_name)
	_set_bar("target_bar", target_hp, target_max)
	var cooldowns: Dictionary = _data.get("cooldowns", {}) if _data.get("cooldowns", {}) is Dictionary else {}
	var max_cooldowns: Dictionary = _data.get("cooldown_max", {}) if _data.get("cooldown_max", {}) is Dictionary else {}
	var hints: Dictionary = _data.get("control_hints", {}) if _data.get("control_hints", {}) is Dictionary else {}
	for slot: String in _abilities:
		var id:=str(_data.get("selected_power","arc")) if slot=="attack" else slot
		var detail: Dictionary = _abilities[slot]
		var remaining := 0.0
		var maximum := 1.0
		var cd: Variant = cooldowns.get("attack",0.0) if slot=="attack" else cooldowns.get(id,0.0)
		if cd is Dictionary:
			remaining = float(cd.get("remaining", cd.get("time", 0.0)))
			maximum = maxf(0.01, float(cd.get("max", 1.0)))
		else:
			remaining = float(cd)
			var known_max := float(max_cooldowns.get(id, max_cooldowns.get("arc", 0.0) if id == "attack" else 0.0))
			if known_max > 0.0:
				maximum = maxf(0.01, known_max)
			else:
				maximum = maxf(1.0, float(detail.get("previous_max", 1.0)))
				if remaining > maximum:
					maximum = remaining
					detail["previous_max"] = maximum
		var allowed := _is_unlocked(id)
		if id=="flight":allowed=bool(_data.get("flight_allowed",true))
		if id=="power_next":allowed=int(_data.get("power_count",1))>1
		var compact:bool=bool(_data.get("foldframe_compact",false))
		var folding:bool=bool(_data.get("foldframe_transition",false))
		if (compact or folding) and id in ["arc","attack","pulse","shield","slow","meteor","thread","forge","prism","inertia","sprint","plasma","flight","power_next"]:allowed=false
		var button: Button = detail["button"]
		var disabled := not allowed or remaining > 0.04 or (id=="foldframe" and folding)
		if button.disabled != disabled:
			button.disabled = disabled
		var dial: CooldownDial = detail["dial"]
		# Resolve the final presentation amount once. An active progress power
		# overrides the cooldown; writing both values invalidated its draw cache.
		var dial_amount:=1.0 if not allowed else remaining / maximum
		var state: Label = detail["status"]
		var primary := bool(detail.get("primary", false))
		var accent: Color = detail.get("accent", TEAL)
		var ability_caption: Label = detail["caption"]
		var icon: TextureRect = detail["icon"]
		if slot=="attack":
			var desired:=_ability_name(id)
			if ability_caption.text!=desired:
				_fit_label(ability_caption,desired);button.tooltip_text=desired;button.accessibility_name=desired
				icon.texture=_icon(_ability_icon(id))
			accent={"arc":AMBER,"pulse":Color("#e1a24c"),"shield":Color("#5cbbff"),"slow":Color("#b9a9ff"),"plasma":Color("#ff739d"),"thread":Color("#c5abff"),"meteor":Color("#ff713b")}.get(id,AMBER)
			if detail.get("selected_accent")!=accent:
				detail["selected_accent"]=accent
				button.add_theme_stylebox_override("normal",_box_style(Color(accent.r,accent.g,accent.b,.96),accent,19,1,20))
				button.add_theme_stylebox_override("hover",_box_style(accent.lightened(.12),accent,19,2,19))
				button.add_theme_stylebox_override("pressed",_box_style(accent.darkened(.12),accent,19,2,19))
				if touch_enabled:
					for state_name in ["normal","hover","pressed"]:
						button.get_theme_stylebox(state_name).set_expand_margin_all(-5.0)
		if id=="counterpart":
			var stage:=str(_data.get("counterpart_state","idle"))
			var text_:String=tr_ui("STOP","أوقف") if stage=="recording" else (tr_ui("REPLAY","أعد") if stage=="ready" else (tr_ui("CANCEL","ألغِ") if stage=="playing" else tr_ui("RECORD","سجّل")))
			if ability_caption.text!=text_:
				_fit_label(ability_caption,text_);button.accessibility_name=text_;button.tooltip_text=text_
		if id=="foldframe":
			var text_:=tr_ui("STAND","قف") if compact else tr_ui("FOLD","اطوِ")
			if ability_caption.text!=text_:
				_fit_label(ability_caption,text_);button.accessibility_name=text_;button.tooltip_text=text_
		if id == "lamp" and not bool(_data.get("lamp_on", false)):
			accent = MUTED
		var on_solid := primary and not button.disabled
		var foreground := INK if on_solid else BRIGHT
		var accent_fg := INK if on_solid else accent
		var state_fg := INK if on_solid else MUTED
		if ability_caption.get_theme_color("font_color") != foreground:
			ability_caption.add_theme_color_override("font_color", foreground)
		if icon.modulate != accent_fg:
			icon.modulate = accent_fg
		if state.get_theme_color("font_color") != state_fg:
			state.add_theme_color_override("font_color", state_fg)
		if dial.ready_color != accent_fg:
			dial.ready_color = accent_fg
			dial.queue_redraw()
		var caption_state := ""
		if id=="counterpart" and str(_data.get("counterpart_state","idle")) in ["recording","playing"]:
			var progress:=clampf(float(_data.get("counterpart_progress",0.0)),0.0,1.0)
			dial_amount=1.0-progress
			caption_state="%d%%"%int(progress*100)
		elif id=="thread" and float(_data.get("thread_progress",0.0))>0.0:
			var progress:=clampf(float(_data.thread_progress),0.0,1.0)
			dial_amount=1.0-progress
			caption_state="%d%%"%int(progress*100.0)
		elif id=="inertia" and float(_data.get("inertia_pending",0.0))>0.0:
			dial_amount=clampf(float(_data.inertia_pending)/7.2,0.0,1.0)
			caption_state=tr_ui("CANCEL","إلغاء")
		elif id=="foldframe" and folding:
			dial_amount=clampf(float(_data.get("foldframe_remaining",0.0))/.28,0.0,1.0)
			caption_state=tr_ui("FORMING","تحوّل")
		elif id=="counterpart" and allowed and not bool(_data.get("counterpart_inside",true)):
			caption_state=tr_ui("ENTER COURT","ادخل الساحة")
		elif not allowed:
			caption_state = tr_ui("LOCKED", "مغلق")
		elif id=="foldframe" and compact:
			caption_state=tr_ui("COMPACT","مطوي")
		elif id=="flight" and bool(_data.get("flight_active",false)):
			caption_state=tr_ui("LAND","هبوط")
		elif id == "shield" and bool(_data.get("shield", false)):
			caption_state = tr_ui("ACTIVE", "نشط")
		elif remaining > 0.04:
			caption_state = "%.1fs" % remaining
		elif id == "lamp":
			var lamp_status := tr_ui("ON", "مضاء") if bool(_data.get("lamp_on", false)) else tr_ui("OFF", "مطفأ")
			caption_state = lamp_status if touch_enabled else "L · " + lamp_status
		else:
			caption_state = str(hints.get(id, tr_ui("READY", "جاهز") if touch_enabled else DESKTOP_KEYS.get(id, "—")))
		dial.set_amount(dial_amount)
		if state.text != caption_state:
			_fit_label(state, caption_state)
			button.accessibility_description = caption_state

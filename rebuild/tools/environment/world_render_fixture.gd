extends Node3D
## Environment-only Godot render fixture; not the production game UI/entry.
var world: Node3D
var cam: Camera3D
var index := 0
var detail := false
var plate: Label

func _ready() -> void:
	world = load("res://world/world.gd").new()
	add_child(world)
	cam = Camera3D.new()
	cam.fov=69.0
	cam.far=400.0
	add_child(cam)
	cam.current=true
	var layer=CanvasLayer.new()
	add_child(layer)
	plate=Label.new()
	plate.position=Vector2(15,12)
	plate.add_theme_font_size_override("font_size",18)
	plate.add_theme_color_override("font_color",Color("#ece3c2"))
	plate.add_theme_color_override("font_outline_color",Color("#111a20"))
	plate.add_theme_constant_override("outline_size",7)
	layer.add_child(plate)
	_scene(0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode>=KEY_1 and e.keycode<=KEY_5:
			_scene(e.keycode-KEY_1)
		elif e.keycode==KEY_C:
			detail=not detail
			_place_camera()
		elif e.keycode==KEY_O and index==0:
			world.set_roof_open(true)
			cam.position=Vector3(0,2.8,13)
			cam.look_at(Vector3(0,20.0,-5),Vector3.UP)
			plate.text="SCRAPSTORM • IRON CITY / ROOF OPEN\nGodot WebGL environment fixture"
			_finish("roof_open")

func _scene(i: int) -> void:
	index=i
	detail=false
	world.build_sector(index)
	_place_camera()

func _place_camera() -> void:
	if detail:
		var locations=[
			Vector3(-7,9.5,34),Vector3(-8,9.7,33),Vector3(10,8.3,33),
			Vector3(10.5,8.1,34),Vector3(-8,8.1,16)
		]
		var targets=[
			Vector3(-27,8.1,23),Vector3(-28,7.9,22.3),Vector3(26.1,5.4,21.4),
			Vector3(26,5.1,24),Vector3(-26,8,4.4)
		]
		cam.position=locations[index]
		cam.look_at(targets[index],Vector3.UP)
	else:
		cam.position=Vector3(0,3.05,35)
		cam.look_at(Vector3(0,5.6,-25),Vector3.UP)
	var names=["IRON CITY","RUST DESERT","FROST GARDEN","THE DEEP","EDGE OF THE SHIP"]
	plate.text="SCRAPSTORM • %s / %s\nGodot WebGL environment fixture"%[names[index],"DETAIL" if detail else "ENTRY"]
	_finish("detail" if detail else "entry")

func _finish(mode: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	print("SS_WORLD_RENDER_READY %d %s"%[index,mode])

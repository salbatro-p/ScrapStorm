extends Node
const Main=preload("res://main.tscn")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
var game
var current:Node3D
var busy:=false
const CHAPTERS:=[1,3,6,7,9,11,13]
func frames(n:int)->void:
 for i in n:await get_tree().process_frame
func _ready()->void:
 game=Main.instantiate();add_child(game);await frames(7);select(0)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func position_near(marker:Node3D)->void:
 # Render-only fixture chosen anchored clear by the actual walking gate.
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.40;capsule.height=1.75
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=capsule;query.collision_mask=1
 var base:Vector3=marker.global_position
 for direction:Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
  var at:Vector3=base+direction*2.0
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2,at-Vector3.UP*2,1))
  if hit.is_empty() or absf(hit.position.y-base.y)>.6:continue
  at.y=hit.position.y+.14;query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.875)
  if not space.intersect_shape(query,1).is_empty():continue
  var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.86,base+Vector3.UP*.48,1)
  if not space.intersect_ray(ray).is_empty():continue
  game.player.global_position=at;game.player.velocity=Vector3.ZERO
  await frames(5);aim(base+Vector3.UP*.36);await frames(5);return
func boot(sector:int)->void:
 var idx:int=CHAPTERS[sector]
 game.campaign.restore({"version":1,"chapter":idx,"ending":"awaken" if idx>=10 else "","afterlight_decision":"transmit" if idx>=12 else "","upgrades":{},"graphics":"quality","has_checkpoint":true})
 game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 game._action("chapter_begin");await frames(8)
 for e in get_tree().get_nodes_in_group("enemy"):e.set_physics_process(false)
 var records:Array=game.bonus_markers.filter(func(n):return n.has_meta("field_record_id"))
 current=records[0]
 await position_near(current)
 game._refresh_hud()
func select(id:int)->void:
 if busy:return
 busy=true
 if id<=6:
  await boot(id)
 elif id==7:
  game.hud.action.emit("interact",null);await frames(8)
 elif id==8:
  game._action("pause");game._action("archive");game.hud._dispatch("archive_filter","echo")
 elif id==9:
  game._action("archive_back");game._action("settings");game.hud._dispatch("language","ar");game._action("settings_back");game._action("archive");game.hud._dispatch("archive_filter","echo")
 await frames(4);await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"chapter":game.campaign.chapter+1,"screen":game.hud.screen,"record":str(current.get_meta("field_record_id")) if is_instance_valid(current) else "","completed":current.completed if is_instance_valid(current) else false,"collected":game.campaign.field_records.size(),"lang":game.campaign.language,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)

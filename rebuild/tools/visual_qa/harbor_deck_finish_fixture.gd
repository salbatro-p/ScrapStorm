extends Node
const Main=preload("res://main.tscn")
var game
var intervals:Array[float]=[]
var recording:=false
var last_time:=0
var start_time:=0
var start_frames:=0
var stage:=0
var actor_nodes:Array[Node3D]=[]
var base_scale:=0.65
var tex:Texture2D
var diagnostic:Camera3D
var variants:Dictionary={}
var source_meshes:Dictionary={}
func _ready()->void:
 game=Main.instantiate();add_child(game)
 for i in range(6):await get_tree().process_frame
 game.campaign.restart();game.campaign.ending="awaken";game.campaign.afterlight_decision="transmit";game.campaign.chapter=12;game.campaign.graphics="performance"
 game._load_sector(6)
 game._set_state("play");game.hud.show_game()
 game.set_physics_process(false)
 # Deterministic actual render scene: same authored spawn and actor poses,
 # native LOD decision, no AI motion while measuring render-only cost.
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):
   e._lod_clock=0;e._update_lod(e.global_position.distance_to(game.player.global_position),1.0)
   e.set_physics_process(false)
   if is_instance_valid(e._animation):
    e._animation.seek(.45,true);e._animation.pause()
 var target:=Vector3(-17,1.8,23.4)
 var direction:Vector3=game.player.camera.global_position.direction_to(target)
 game.player.look(Vector2(-wrapf(atan2(-direction.x,-direction.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(direction.y,-1,1))-game.player.pitch)/.003))
 game.player.active=false
 game._refresh_hud()
 actor_nodes.append(game.player.first_person_gear)
 for n in [game.nora,game.companion]:
  if is_instance_valid(n):actor_nodes.append(n)
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):actor_nodes.append(e)
 tex=game.world._visuals.get_node("HarborDeckFinish").material_override.albedo_texture
 base_scale=get_viewport().scaling_3d_scale
 for node:MultiMeshInstance3D in game.world._render_batch_nodes:
  var group:=str(node.name).trim_prefix("Batch_")
  var key:=group.trim_suffix("_opaque").trim_suffix("_glow")
  if key not in ["basalt_rock","shale_rock","obsidian_rock","cylinder"]:continue
  if key=="cylinder" and not group.ends_with("_glow"):continue
  for rec_name in game.world._batches:
   if str(rec_name).get_slice(":",0)!=key:continue
   source_meshes[node]=game.world._batches[rec_name].mesh;variants[node]=node.multimesh.mesh;break
 diagnostic=Camera3D.new();diagnostic.fov=65;diagnostic.far=160;add_child(diagnostic)
 select(0)
func select(id:int)->void:
 if recording:return
 stage=id
 var deck:MeshInstance3D=game.world._visuals.get_node("HarborDeckFinish")
 deck.visible=true
 deck.material_override.albedo_texture=tex if id in [1,2,5,7,9] else null
 deck.material_override.albedo_color=Color.WHITE if id in [1,2,5,7,9] else Color("#4b6463")
 game.hud.visible=id<4
 for n in actor_nodes:n.visible=true
 get_viewport().scaling_3d_scale=base_scale
 if id<4:
  game.campaign.graphics="performance";game._apply_runtime_preferences();game.player.camera.current=true
 else:
  game.campaign.graphics="quality" if id>=8 else "performance";game._apply_runtime_preferences()
  var at:=Vector3(-17,.2,27) if id<6 else (Vector3(6,.2,3) if id<8 else Vector3(0,.2,-32))
  diagnostic.global_position=at+Vector3(5.0,3.2,5.8);diagnostic.look_at(at,Vector3.UP);diagnostic.current=true
 deck.visible=true
 deck.material_override.albedo_texture=tex if id in [1,2,5,7,9] else null
 deck.material_override.albedo_color=Color.WHITE if id in [1,2,5,7,9] else Color("#4b6463")
 intervals.clear()
 for i in range(15):await get_tree().process_frame
 await RenderingServer.frame_post_draw
 start_time=Time.get_ticks_usec();last_time=start_time;start_frames=Engine.get_frames_drawn();recording=true
func _process(_dt:float)->void:
 if not recording:return
 var now:=Time.get_ticks_usec();intervals.append((now-last_time)*.001);last_time=now
 if now-start_time<6_000_000:return
 recording=false
 var sorted:=intervals.duplicate();sorted.sort()
 var count:=sorted.size()
 print("PROFILE_STAGE ",stage," ",JSON.stringify({"stage":stage,"scale":get_viewport().scaling_3d_scale,"fps":(Engine.get_frames_drawn()-start_frames)*1000000.0/(now-start_time),"frames":Engine.get_frames_drawn()-start_frames,"elapsed_ms":(now-start_time)*.001,"p95_ms":sorted[mini(count-1,ceili(count*.95)-1)],"p99_ms":sorted[mini(count-1,ceili(count*.99)-1)],"max_ms":sorted.back(),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"samples_ms":intervals}))

func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)

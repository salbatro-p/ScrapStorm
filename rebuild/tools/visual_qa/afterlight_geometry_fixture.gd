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
var diagnostic:Camera3D
var variants:Dictionary={}
var source_meshes:Dictionary={}
func _ready()->void:
 game=Main.instantiate();add_child(game)
 for i in range(6):await get_tree().process_frame
 game.campaign.restart();game.campaign.ending="awaken";game.campaign.chapter=10;game.campaign.graphics="performance"
 game._load_sector(5)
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
 var target:=Vector3(-23,4.5,22)
 var direction:Vector3=game.player.camera.global_position.direction_to(target)
 game.player.look(Vector2(-wrapf(atan2(-direction.x,-direction.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(direction.y,-1,1))-game.player.pitch)/.003))
 game.player.active=false
 game._refresh_hud()
 actor_nodes.append(game.player.first_person_gear)
 for n in [game.nora,game.companion]:
  if is_instance_valid(n):actor_nodes.append(n)
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):actor_nodes.append(e)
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
 var low:=id in [1,2,5,7,8,9]
 for n in variants:n.multimesh.mesh=variants[n] if low else source_meshes[n]
 game.hud.visible=id<4 or id>=8
 for n in actor_nodes:n.visible=true
 get_viewport().scaling_3d_scale=.55 if id==8 else base_scale
 if id in [4,5,6,7]:
  var kind:="basalt_rock" if id<6 else "fractured_crystal"
  var center:=Vector3.ZERO;var chosen:=false;var best:=INF
  for name in game.world._batches:
   if str(name).get_slice(":",0)!=kind:continue
   for pose:Transform3D in game.world._batches[name].transforms:
    if pose.basis.get_scale().length()>7.0:continue
    var d:=pose.origin.distance_to(game.player.global_position)
    if d<best:best=d;center=pose.origin;chosen=true
  if chosen:
   diagnostic.global_position=center+Vector3(3.3,2.1,4.5);diagnostic.look_at(center+Vector3.UP*.3,Vector3.UP);diagnostic.current=true
 else:game.player.camera.current=true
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

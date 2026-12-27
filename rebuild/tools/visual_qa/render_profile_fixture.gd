extends Node
const Main=preload("res://main.tscn")
var game:Node
var groups:Dictionary={}
var baseline:Dictionary={}
var original_visibility:Dictionary={}
var stage:=-1
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game)
 for i in range(10):await get_tree().process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 game._action("chapter_begin")
 for i in range(30):await get_tree().physics_frame
 game.live.process_mode=Node.PROCESS_MODE_DISABLED
 game.set_process(false);game.set_physics_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 groups["world_labels"]=game.world._generated.find_children("*","Label3D",true,false)
 var world_batches:Array=game.world._render_batch_nodes.duplicate()
 groups["world_batches"]=world_batches
 var models:Array=[]
 for enemy in get_tree().get_nodes_in_group("enemy"):
  if is_instance_valid(enemy._model):models.append(enemy._model)
 groups["enemy_models"]=models
 groups["gauntlet"]=[game.player.first_person_gear]
 var actors:Array=[]
 for actor in [game.companion,game.nora]:
  if is_instance_valid(actor):actors.append(actor)
 groups["companions"]=actors
 var labels:Array=[]
 for n in game.live.find_children("*","Label3D",true,false):
  if not game.world.is_ancestor_of(n):labels.append(n)
 groups["objective_labels"]=labels
 groups["world_props"]=[game.world._props]
 groups["hud"]=[game.hud]
 for group in groups.values():
  for node in group:
   if is_instance_valid(node):original_visibility[node]=node.visible
 await steady_profile()
 select(0)
func select(next:int)->void:
 if busy:return
 busy=true;stage=next
 for node in original_visibility:
  if is_instance_valid(node):node.visible=original_visibility[node]
 var tags=["baseline","world_labels","world_batches","enemy_models","gauntlet","companions","objective_labels","world_props","hud"]
 var tag:String=tags[next]
 if next>0:
  for node in groups[tag]:
   if is_instance_valid(node):node.hide()
 for i in range(8):await get_tree().process_frame
 await RenderingServer.frame_post_draw
 var draws:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 var prims:=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 print("PROFILE_STAGE ",next," ",JSON.stringify({"tag":tag,"draws":draws,"primitives":prims,"nodes":groups.get(tag,[]).size()}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_8:
  select(e.physical_keycode-KEY_0)

func steady_profile()->void:
 for i in range(30):await RenderingServer.frame_post_draw
 var samples:Array[float]=[]
 var prev:=Time.get_ticks_usec()
 for i in range(80):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  samples.append(float(now-prev)/1000.0)
  prev=now
 var ordered:=samples.duplicate()
 ordered.sort()
 var total:=0.0
 for sample in samples:total+=sample
 print("STEADY_PROFILE ",JSON.stringify({"samples_ms":samples,"frames":samples.size(),"fps":1000.0*samples.size()/total,"p50_ms":ordered[39],"p95_ms":ordered[75],"p99_ms":ordered[79],"max_ms":ordered[79],"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))

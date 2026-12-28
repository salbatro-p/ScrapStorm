extends SceneTree
const Main=preload("res://main.tscn")
const FX=preload("res://gameplay/effects.gd")
const Enemy=preload("res://gameplay/enemy.gd")
const Catalog=preload("res://gameplay/enemy_catalog.gd")
var n:=0
var fails:Array[String]=[]
var game
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(count:int)->void:
 for i in count:await physics_frame
func run()->void:
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(20)
 check(game.state=="play","real main scene")
 for foe in get_nodes_in_group("enemy"):foe.queue_free()
 await process_frame
 var fx:Node3D=game.fx
 var start:Vector3=game.player.global_position
 var normal:ScrapEnemy=game._spawn_enemy("patrol",start+Vector3(3,0,0))
 var boss:ScrapEnemy=game._spawn_enemy("rust",start+Vector3(-3,0,0))
 normal.set_physics_process(false);boss.set_physics_process(false);await ticks(2)
 var money:int=game.campaign.scrap;var kills:int=game.challenge_score
 # Fixture forces the real defeat lifecycle, not the live campaign path.
 normal._die();boss._die()
 check(fx.scraps.size()==2 and game.challenge_score==kills+2,"both production defeat signals create a reward")
 check(game.campaign.scrap==money,"defeat alone does not grant uncollected scraps")
 var standard:Node3D=fx.scraps[0];var special:Node3D=fx.scraps[1]
 check(not bool(standard.get_meta("guardian_core")) and bool(special.get_meta("guardian_core")),"actual normal and guardian reward classes")
 check(int(standard.get_meta("value"))==Catalog.get_profile("patrol").scrap and int(special.get_meta("value"))==Catalog.get_profile("rust").scrap,"exact original economy")
 check(standard.get_child_count()==2 and special.get_child_count()==2,"same two draw nodes per item")
 var s0:MeshInstance3D=standard.get_child(0);var s1:MeshInstance3D=standard.get_child(1)
 var c0:MeshInstance3D=special.get_node("Core");var c1:MeshInstance3D=special.get_node("Cage")
 check(s0.mesh is PrismMesh and s1.mesh is TorusMesh,"legacy normal geometry preserved")
 check(c0.mesh.get_surface_count()==1 and c1.mesh.get_surface_count()==1,"new reward one surface per node")
 check(c0.mesh.get_aabb().size.y>.55 and c1.mesh.get_aabb().size.y>.80,"distinct tall silhouette")
 check(special.get_children().all(func(x):return x is MeshInstance3D),"visual-only geometry")
 var tris:=c0.mesh.get_faces().size()/3+c1.mesh.get_faces().size()/3
 check(tris<=200,"mobile core primitive budget")
 print("REWARD_GEOMETRY standard=",s0.mesh.get_faces().size()/3+s1.mesh.get_faces().size()/3," core=",tris)
 # Repeated pickups reuse immutable geometry, including normals' old primitives.
 for i in range(12):
  fx.loot(start+Vector3(10+i,0,0),1,i%2==0)
  var drop:Node3D=fx.scraps.back()
  var m0:MeshInstance3D=drop.get_child(0);var m1:MeshInstance3D=drop.get_child(1)
  check(m0.mesh==(c0.mesh if i%2==0 else s0.mesh) and m1.mesh==(c1.mesh if i%2==0 else s1.mesh),"shared geometry "+str(i))
  drop.queue_free();fx.scraps.pop_back()
 await process_frame
 # Initial position remains distinct. Normal pickup grants its original value,
 # and the main loop emits normal notice. Then collect the boss core.
 game.player.global_position=standard.global_position-Vector3.UP*.8
 await ticks(2)
 check(game.campaign.scrap==money+8 and game.hp_notice=="+8 scrap","normal collection and notice")
 check(fx.audio_voices.any(func(v):return v.family=="collect" and v.node.bus==&"Cues"),"normal keeps original collection cue")
 game.player.global_position=special.global_position-Vector3.UP*.8
 await ticks(2)
 check(game.campaign.scrap==money+8+52 and game.hp_notice=="Guardian core · +52 scrap","real guardian collection and notice")
 check(fx.audio_voices.any(func(v):return v.family=="core_collect" and v.node.bus==&"Cues" and v.node.stream==load("res://assets/audio/core_collect.wav")),"guardian has distinct original spatial cue")
 game._refresh_hud()
 game._action("pause");game._action("settings");game._action("language","ar");game._action("settings_back");game._action("resume")
 check(game.campaign.language=="ar" and game.hp_notice=="استُعيد قلب الحارس · +52 خردة","actual live Arabic notice translates after settings change")
 await ticks(8)
 check(game.campaign.scrap==money+60 and fx.scraps.is_empty(),"no duplicate pickup on later frames")
 check(fx.last_collected_core_scrap==0,"collection category resets each frame")
 # Magnet path, not a reward grant: item must still physically reach radius.
 game.player.global_position=start
 fx.loot(start+Vector3(5,0,0),17,true)
 var drop:Node3D=fx.scraps.back()
 var at:Vector3=drop.global_position
 var magnet_before:int=game.campaign.scrap
 var now:int=fx.move_loot(game.player,1.0/60.0,true)
 check(now==0 and drop.global_position.distance_to(at)>.01 and game.campaign.scrap==magnet_before,"magnet only moves reward")
 game.magnet_time=2.0
 for i in range(45):
  if fx.scraps.is_empty():break
  await physics_frame
 check(fx.scraps.is_empty() and game.campaign.scrap==magnet_before+17,"magnetic collection is exact")
 # Mixed loot must not misattribute common scrap to the guardian.
 game.magnet_time=0
 var mixed_at:Vector3=game.player.global_position
 fx.loot(mixed_at,3,false);fx.loot(mixed_at,11,true)
 var mixed_before:int=game.campaign.scrap
 await ticks(2)
 check(game.campaign.scrap==mixed_before+14 and game.hp_notice=="غنائم +14 · قلب الحارس 11","mixed pickup receipt shows exact total and guardian part")
 game._action("pause");game._action("settings");game._action("language","en");game._action("settings_back");game._action("resume")
 check(game.campaign.language=="en" and game.hp_notice=="Loot +14 · core 11","mixed notice translates in place")
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("GUARDIAN_REWARD_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)

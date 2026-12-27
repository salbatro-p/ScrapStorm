extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var checks:=0;var failures:=0
var walk_m:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(id:String,v:Variant=null)->void:game.hud.action.emit(id,v)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func walk(target:Vector3,nmax:int=900)->bool:
 var previous:Vector3=game.player.global_position
 for i in range(nmax):
  var d:=Vector2(target.x-game.player.global_position.x,target.z-game.player.global_position.z)
  if d.length()<.50:
   game.player.touch_move=Vector2.ZERO;await ticks(3);return true
  var v:Vector3=game.player.global_basis.inverse()*Vector3(d.x,0,d.y).normalized()
  game.player.touch_move=Vector2(v.x,v.z);await physics_frame
  walk_m+=previous.distance_to(game.player.global_position);previous=game.player.global_position
 game.player.touch_move=Vector2.ZERO;return false
func run()->void:
 root.size=Vector2i(1280,720)
 var c=Campaign.new()
 check(not c.begin_harbor(),"new arc cannot start from new game")
 for decision in ["transmit","preserve"]:
  var old={"version":1,"chapter":11,"ending":"awaken","afterlight_decision":decision,"upgrades":{"armor":2},"scrap":124,"echoes":{"5:signal":true},"has_checkpoint":true}
  check(c.restore(old) and c.begin_harbor(),"old Afterlight save opens next arc "+decision)
  check(c.chapter==12 and c.ending=="awaken" and c.afterlight_decision==decision and c.upgrades.armor==2 and c.scrap==124 and c.echoes.has("5:signal"),"preserves both decisions, inventory, lore")
  check(not c.begin_harbor() and not c.choose_harbor("blueprints"),"no duplicate episode or premature outcome")
  check(c.save_at("user://harbor-compat-save.json"),"third arc checkpoint writes")
  var restored=Campaign.new();check(restored.load_at("user://harbor-compat-save.json") and restored.chapter==12 and restored.afterlight_decision==decision,"independent legacy upgrade readback")
 check(not c.restore({"version":1,"chapter":12,"ending":"awaken","upgrades":{}}),"Harbor requires completed prior arc")
 game=Main.instantiate();root.add_child(game);await ticks(6)
 game.campaign.restore({"version":1,"chapter":11,"ending":"wait","afterlight_decision":"preserve","upgrades":{"armor":1},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();action("continue");await ticks(5)
 check(game.hud.screen=="archive_review" and game.hud._harbor_available,"old completed Afterlight shows new continuation")
 action("harbor_begin");await ticks(8)
 if game.state=="cinematic":action("cinematic_skip");await ticks(4)
 check(game.campaign.chapter==12 and game.state=="chapter","actual harbor launch")
 action("chapter_begin");await ticks(8)
 check(game.state=="play" and game.sector_data.sector_name=="Folded Harbor" and game._forge_unlocked() and game._thread_unlocked(),"both powers available with actual new sector")
 # Isolate construction/locomotion from AI for this feature fixture only.
 # An independent unseeded fourteen-chapter route keeps actual enemies.
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.process_mode=Node.PROCESS_MODE_DISABLED
 var a:Node3D=game.forge_markers.span_a
 check(await walk(a.global_position+Vector3(0,0,2.25)),"natural movement reaches socket A")
 var energy:float=game.player.energy
 aim(a.global_position+Vector3.UP*9.0);await ticks(3);action("forge")
 check(game.world.forge_system.status("span_a")=="empty" and game.player.energy>=energy-.01,"wrong aim cannot spend or build")
 action("interact");check(game.campaign.progress==0,"no fake progress before build")
 aim(a.global_position+Vector3.UP*1.26);await ticks(3);action("forge");await ticks(12)
 check(game.world.forge_system.status("span_a")=="building" and game.forge_spending.has("span_a"),"actual power starts construction and accounts charge")
 var elapsed:float=game.world.forge_system.structures.span_a.elapsed
 action("pause");await ticks(75)
 check(game.world.forge_system.status("span_a")=="building" and is_equal_approx(game.world.forge_system.structures.span_a.elapsed,elapsed),"pause suspends build without phantom collider")
 action("resume");await ticks(80)
 check(game.world.forge_system.is_ready("span_a") and bool(a.get_meta("forge_survey")),"physics commit relocates only actual survey marker")
 action("interact");check(game.campaign.progress==0,"cannot verify from near bank")
 check(await walk(a.global_position) and game.player.is_on_floor(),"real first bridge crossing")
 action("interact");await ticks(2)
 check(game.campaign.progress==1 and a.completed,"verified crossing produces progress")
 var b:Node3D=game.forge_markers.span_b
 check(await walk(b.global_position+Vector3(0,0,2.2)),"natural movement to second socket")
 aim(b.global_position+Vector3.UP*1.26);await ticks(4);action("forge");await ticks(80)
 check(game.world.forge_system.is_ready("span_b"),"second real cast completes")
 check(await walk(b.global_position),"natural second bridge crossing")
 action("interact");await ticks(6)
 check(game.campaign.progress==2 and is_instance_valid(game.exit_marker),"two crossings unlock final path")
 check(await walk(game.exit_marker.global_position),"natural walk to actual exit")
 action("interact");await ticks(8)
 check(game.state=="chapter" and game.campaign.chapter==13 and game.world.forge_system.is_ready("span_a") and game.world.forge_system.is_ready("span_b"),"new chapter retains bridges and old choices")
 action("chapter_begin");await ticks(12)
 check(is_instance_valid(game.active_boss) and game.active_boss.kind=="tidewarden" and game.active_boss.visual_source=="res://assets/characters/mobile/tidewarden.glb","new original animated boss present")
 check(game.active_boss._animation!=null and game.active_boss._animation.get_animation_list().size()>=5,"five native boss animations")
 # Separate placement/cover fixture at exact intended socket, not a route.
 game.active_boss.process_mode=Node.PROCESS_MODE_DISABLED
 var cover:Node3D=game.forge_markers.cover_a
 game.player.global_position=cover.global_position+Vector3(0,.15,1.8);await ticks(4)
 aim(cover.global_position+Vector3.UP*1.26);await ticks(4);action("forge");await ticks(80)
 check(game.world.forge_system.is_ready("cover_a"),"same ability creates physical tactical cover")
 game.active_boss.process_mode=Node.PROCESS_MODE_INHERIT
 game.active_boss.take_damage(9999,Vector3.FORWARD);await ticks(20)
 check(game.campaign.progress==1 and is_instance_valid(game.exit_marker),"actual boss death unlocks ledger")
 game.player.global_position=game.exit_marker.global_position+Vector3.UP*.15;await ticks(4);action("interact")
 check(game.state=="harbor_ending" and game.hud.screen=="harbor_choice","new decision UI")
 action("archive_decision","transmit");check(game.campaign.afterlight_decision=="preserve","cannot overwrite former arc choice")
 action("harbor_decision","blueprints");await ticks(2)
 check(game.campaign.ending=="wait" and game.campaign.afterlight_decision=="preserve" and game.campaign.harbor_decision=="blueprints","three independent choices persist")
 var loaded=Campaign.new();check(loaded.load_at() and loaded.chapter==13 and loaded.harbor_decision=="blueprints","final independent disk readback")
 action("harbor_explore");await ticks(8)
 check(game.campaign.mode=="harbor_free" and game.world.forge_system.is_ready("span_a"),"replayable Harbor preserves bridges")
 check(game._forge_unlocked(),"reward and prior power available in expedition")
 print("HARBOR_CAMPAIGN_GATE ",checks-failures,"/",checks," natural_fixture_walk_m=",walk_m)
 game.queue_free();await process_frame;OS.delay_msec(500);quit(0 if failures==0 else 1)

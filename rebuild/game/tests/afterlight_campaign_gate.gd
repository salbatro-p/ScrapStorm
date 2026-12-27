extends SceneTree
## Isolated production mechanic fixtures. No claim of an unseeded playthrough.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(name:String,value:Variant=null)->void:game.hud.action.emit(name,value)
func _initialize()->void:call_deferred("run")
func move_fixture(p:Vector3)->void:
 game.player.global_position=p+Vector3.UP*.2
 game.player.velocity=Vector3.ZERO
 await ticks(3)
func near(m:Node3D)->void:
 await move_fixture(m.global_position+Vector3(0,0,1.6))
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 var yaw:=atan2(-d.x,-d.z);var pitch:=asin(clampf(d.y,-1,1))
 game.player.look(Vector2(-wrapf(yaw-game.player.yaw,-PI,PI)/.003,-(pitch-game.player.pitch)/.003))

func weave(m:Node3D)->void:
 game.cooldowns["thread"]=0;game.player.energy=game.player.max_energy
 aim(game._thread_center(m));await ticks(3)
 action("thread");await ticks(70)

func run()->void:
 root.size=Vector2i(1280,720)
 var c=Campaign.new()
 check(not c.begin_afterlight(),"cannot skip base arc")
 for ending in ["awaken","wait"]:
  var old={"version":1,"chapter":9,"ending":ending,"upgrades":{"armor":2},"scrap":33,"echoes":{"4:signal":true},"has_checkpoint":true}
  check(c.restore(old) and c.ending==ending,"old ending snapshot restored "+ending)
  check(c.begin_afterlight() and c.chapter==10 and c.scrap==33 and c.upgrades.armor==2 and c.echoes.has("4:signal"),"afterlight preserves previous choices and inventory")
  check(not c.begin_afterlight(),"cannot restart arc through offer")
  check(not c.choose_archive("transmit"),"cannot choose before final")
  check(c.save_at("user://afterlight-fixture.json"),"checkpoint saved")
  var restored=Campaign.new()
  check(restored.load_at("user://afterlight-fixture.json") and restored.chapter==10 and restored.ending==ending and restored.afterlight_decision=="","separate readback")
 check(not c.restore({"version":1,"chapter":10,"upgrades":{}}),"new arc without valid old decision rejected")
 check(not c.restore({"version":1,"chapter":10,"ending":"wait","afterlight_decision":"transmit","upgrades":{}}),"premature archive decision rejected")
 game=Main.instantiate();root.add_child(game);await ticks(5)
 check(not game._thread_unlocked(),"new power is not available in base campaign")
 game.campaign.restore({"version":1,"chapter":9,"ending":"wait","upgrades":{},"scrap":0,"has_checkpoint":true})
 game.campaign.save_at()
 action("continue");await ticks(5)
 check(game.state=="ending_done" and game.hud.screen=="episode","old completed Continue shows real Arc II UI")
 action("afterlight_begin");await ticks(8)
 if game.state=="cinematic":action("cinematic_skip");await ticks(4)
 check(game.state=="chapter" and game.campaign.chapter==10,"actual button begins Arc II")
 action("chapter_begin");await ticks(8)
 check(game.state=="play" and game.mission_markers.size()==3,"three real instruments")
 check(game._thread_unlocked(),"earned new ability available")
 check(game.ambience!=null and game.ambience.playing,"new original ambience playing")
 var first:Node3D=game.mission_markers[0]
 action("pulse");await ticks(2)
 check(bool(first.get_meta("relay_locked")),"remote pulse cannot unlock")
 await near(first);action("interact")
 check(game.campaign.progress==0 and bool(first.get_meta("relay_locked")),"interaction cannot bypass lock")
 action("magnet");await ticks(2)
 check(bool(first.get_meta("relay_locked")),"wrong power rejected")
 # Static geometric occlusion between player and instrument.
 var block:=StaticBody3D.new();block.collision_layer=1;var box:=CollisionShape3D.new()
 var shape:=BoxShape3D.new();shape.size=Vector3(2,2.8,.3);box.shape=shape;block.add_child(box);game.live.add_child(block)
 block.global_position=first.global_position+Vector3(0,1,.8)
 game.cooldowns["pulse"]=0;game.player.energy=game.player.max_energy;await ticks(3)
 action("pulse");await ticks(2);check(bool(first.get_meta("relay_locked")),"occluded pulse cannot unlock")
 block.queue_free();await ticks(3);game.cooldowns["pulse"]=0;game.player.energy=game.player.max_energy
 action("pulse");await ticks(2)
 check(not bool(first.get_meta("relay_locked")) and not first.has_node("ResonanceCage") and game.campaign.progress==0,"correct pulse opens cage without false progress")
 action("interact");await ticks(2)
 check(game.campaign.progress==0,"old power alone cannot recover signature")
 aim(first.global_position+Vector3.UP*8.0);await ticks(3)
 action("thread");check(game.thread_target==null,"wrong aim cannot begin channel")
 aim(game._thread_center(first));await ticks(3)
 action("thread");await ticks(12)
 check(is_instance_valid(game.thread_target) and game.thread_visual.visible and game.thread_visual.get_child_count()==5,"actual five-mesh braided weaving effect")
 aim(first.global_position+Vector3.UP*8.0);await ticks(3)
 check(game.thread_target==null and not bool(first.get_meta("thread_attuned")),"broken aim cancels without signature")
 game.cooldowns.thread=0;aim(game._thread_center(first));await ticks(3);action("thread");await ticks(10)
 var obstruction:=StaticBody3D.new();obstruction.collision_layer=1
 var sh:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(2,2.8,.3);sh.shape=b;obstruction.add_child(sh);game.live.add_child(obstruction)
 obstruction.global_position=first.global_position+Vector3(0,1,.8)
 await ticks(4);check(game.thread_target==null and not bool(first.get_meta("thread_attuned")),"new obstruction interrupts active channel")
 obstruction.queue_free();await ticks(4)
 game.cooldowns.thread=0;aim(game._thread_center(first));await ticks(3);action("thread");await ticks(10)
 action("pause");await ticks(6);check(game.thread_target==null and not game.thread_visual.visible,"pause cancels thread cleanly")
 action("resume");await ticks(3)
 await weave(first)
 check(bool(first.get_meta("thread_attuned")) and game.thread_target==null,"sustained channel weaves actual signature")
 action("interact");await ticks(2)
 check(game.campaign.progress==1 and first.completed and game.campaign.scrap==5,"first recovered once")
 action("interact");check(game.campaign.progress==1 and game.campaign.scrap==5,"no duplicate reward")
 var second:Node3D=game.mission_markers[1];await near(second)
 game.cooldowns["magnet"]=0;game.player.energy=game.player.max_energy;action("magnet");await ticks(2)
 check(not bool(second.get_meta("relay_locked")),"actual magnet opens second")
 await weave(second)
 check(bool(second.get_meta("thread_attuned")),"second signature threaded")
 action("interact");await ticks(2);check(game.campaign.progress==2,"second signature")
 var third:Node3D=game.mission_markers[2];await near(third)
 game.player.invincible_left=0;game.player.energy=game.player.max_energy
 var hp:float=game.player.health
 action("shield");await ticks(2)
 check(not bool(third.get_meta("relay_locked")),"shield verification opens third")
 check(absf(hp-game.player.health-2.4)<.002,"real 80% shield mitigation")
 await weave(third)
 check(bool(third.get_meta("thread_attuned")),"third signature threaded")
 action("interact");await ticks(4)
 check(game.campaign.progress==3 and is_instance_valid(game.exit_marker),"mission completes exactly three instruments")
 await move_fixture(game.exit_marker.global_position);action("interact");await ticks(8)
 check(game.state=="chapter" and game.campaign.chapter==11 and game.campaign.ending=="wait","advance retains initial ending")
 action("chapter_begin");await ticks(12)
 check(is_instance_valid(game.active_boss) and game.active_boss.kind=="witness","witness actual boss")
 if is_instance_valid(game.active_boss):
  var boss:Node3D=game.active_boss
  check(boss.visual_source=="res://assets/characters/witness.glb","native original mesh, no fallback")
  check(boss._animation!=null and boss._animation.get_animation_list().size()>=5,"five actual animated clips")
  check(boss.guard_status=="resonant_shell" and absf(boss._guard_scale(Vector3.FORWARD)-.30)<.001,"witness shell resists 70 percent")
  # Actual channel against a boss, then confirm the mark changes damage without bypassing guard.
  await move_fixture(boss.global_position+Vector3(0,0,7.0))
  await weave(boss)
  check(boss.echo_exposed_left>0 and is_instance_valid(boss._echo_mark) and boss._echo_mark.visible,"combat thread exposes actual enemy")
  boss.state=boss.State.SEEK;boss._update_guard(0)
  var before:float=boss.health
  boss.take_damage(20.0,Vector3.FORWARD)
  check(absf(before-boss.health-6.0)<.002,"thread does not bypass guard")
  # Deliberate state fixture for phase-specific damage rules; no campaign route claim.
  boss.state=boss.State.RECOVER;boss._update_guard(0)
  check(boss.guard_status=="exposed" and boss._guard_scale(Vector3.FORWARD)==1.0,"witness recovery exposed")
  before=boss.health;boss.take_damage(20.0,Vector3.FORWARD)
  check(absf(before-boss.health-23.0)<.002,"actual 15 percent exposed damage effect")
  boss.echo_exposed_left=.025;await ticks(5);check(boss.echo_exposed_left==0.0 and not boss._echo_mark.visible,"echo mark expires in real gameplay")
  boss.take_damage(9999.0,Vector3.FORWARD);await ticks(20)
 check(game.campaign.progress==1 and is_instance_valid(game.exit_marker),"real boss death triggers extraction")
 await move_fixture(game.exit_marker.global_position);action("interact");await ticks(3)
 check(game.state=="archive_ending" and game.hud.screen=="archive_choice","new actual choice UI")
 action("ending","awaken");check(game.campaign.ending=="wait" and game.campaign.afterlight_decision=="","base choice cannot be overwritten")
 action("archive_decision","preserve");await ticks(3)
 check(game.state=="ending_done" and game.campaign.ending=="wait" and game.campaign.afterlight_decision=="preserve","separate choice persisted")
 var loaded=Campaign.new();check(loaded.load_at() and loaded.chapter==11 and loaded.ending=="wait" and loaded.afterlight_decision=="preserve","final independent disk readback")
 action("archive_decision","transmit");check(game.campaign.afterlight_decision=="preserve","no duplicate or changed decision")
 action("afterlight_explore");await ticks(9)
 check(game.state=="play" and game.campaign.mode=="afterlight_free" and game.sector_data.sector_name=="Echolight Basin","earned replayable basin expedition")
 action("shield");await ticks(2)
 check(game.player.shield_left>4.0,"actual Archive Aegis longer shield")
 action("menu");await ticks(4)
 check(game.campaign.mode=="story" and game.campaign.afterlight_decision=="preserve","isolated expedition retains main completion")
 game.campaign.afterlight_decision="transmit"
 game._set_state("ending_done")
 action("afterlight_explore");await ticks(9)
 check(absf(game.player.energy_recovery-12.1)<.001,"actual Signal Capacitor regeneration")
 game._apply_player_stats(false)
 check(absf(game.player.energy_recovery-12.1)<.001,"perk is idempotent")
 var results={"checks":checks,"passed":checks-fails,"failed":fails}
 print("AFTERLIGHT_CAMPAIGN_GATE ",JSON.stringify(results))
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame;quit(0 if fails==0 else 1)

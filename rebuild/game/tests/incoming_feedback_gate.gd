extends SceneTree
const Main=preload("res://main.tscn")
var checks:=0;var failures:=0;var game
func _initialize()->void:call_deferred("run")
func check(b:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if b else "FAIL ",s)
 if not b:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(7)
 game.campaign.restart();game._start_chapter();await ticks(7);game._action("chapter_begin");await ticks(8)
 var cross:Control=game.hud._hud["crosshair"]
 var p:CharacterBody3D=game.player
 p.take_damage(10.0,p.global_position+Vector3.RIGHT*5.0)
 check(cross.threats.size()==1 and is_equal_approx(cross.relative_threat_angle(cross.threats[0].bearing),PI/2),"right-side actual damage arrow")
 check(not bool(cross.threats[0].shielded),"unshielded marker")
 var n:int=cross.threats.size()
 p.take_damage(10.0,p.global_position+Vector3.BACK*5.0)
 check(cross.threats.size()==n,"invulnerability prevents false second signal")
 cross.set_facing(-PI/2)
 check(absf(cross.relative_threat_angle(cross.threats[0].bearing))<.001,"world bearing remains correct when turning")
 p.invincible_left=0.0;p.give_shield(3.0)
 var old:float=p.health;p.take_damage(10.0,p.global_position+Vector3.BACK*5.0)
 check(is_equal_approx(old-p.health,2.0) and cross.threats.any(func(e):return e.shielded),"actual mitigated hit uses shield cue")
 cross.register_incoming(0.0,0.0,false);cross.register_incoming(PI/2,0.0,false);cross.register_incoming(-PI/2,0.0,false)
 check(cross.threats.size()==3,"maximum three simultaneous bearings")
 cross._process(1.0);check(cross.threats.is_empty() and not cross.is_processing(),"expired cues stop idle processing")
 p.invincible_left=0.0;p.take_damage(1.0,p.global_position)
 check(cross.threats.is_empty(),"no fabricated direction for zero displacement")
 game._action("pause")
 check(game._screen_shake==0.0 and p.camera.h_offset==0.0,"pause clears residual camera motion")
 game._action("resume")
 check(game.hud._hud["crosshair"].threats.is_empty(),"resume has no stale attack hint")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("INCOMING_FEEDBACK_GATE ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)

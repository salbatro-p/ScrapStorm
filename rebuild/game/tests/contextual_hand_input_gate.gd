extends SceneTree
## Real gameplay production HUD and camera; no direct view-model animation calls.
const Main=preload("res://main.tscn")
var game
var successes:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 if ok:successes+=1
 else:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(6)
 game.campaign.restart();game.campaign.chapter=2;game._start_chapter();await frames(5);game.hud.action.emit("chapter_begin",null);await frames(8)
 for e in get_nodes_in_group("enemy"):e.set_physics_process(false)
 var p=game.player
 ck(game.state=="play" and p.first_person_gear.visible and not p.support_gear.visible,"ordinary play primary only")
 var initial=p.energy;game.hud.action.emit("attack",null);await frames(14)
 ck(p.energy<initial and game.cooldowns.arc>0,"strike uses actual ability dispatch")
 ck(not p.support_gear.visible,"ordinary strike does not summon secondary")
 await frames(35)
 game.hud.action.emit("pulse",null);await frames(5)
 ck(p._support_reveal>0.0 and p._support_reveal<1.0,"actual compress begins continuous raise")
 await frames(10)
 ck(p.support_gear.visible and p._support_reveal==1.0 and game.cooldowns.pulse>0,"secondary fully visible for actual ability")
 game.hud.action.emit("pause",null);var hold=p._support_hold_left;var mix=p._support_reveal;await frames(40)
 ck(p._support_hold_left==hold and p._support_reveal==mix,"pause freezes reveal stage")
 game.hud.action.emit("resume",null);await frames(43)
 ck(p._support_reveal>0.0 and p._support_reveal<1.0,"secondary stow is continuous")
 await frames(22);ck(not p.support_gear.visible and p._support_reveal==0.0 and p.first_person_gear.visible,"secondary disappears after stow")
 print("CONTEXTUAL_HAND_INPUT_GATE ",successes,"/",successes+failures)
 game.queue_free();await process_frame;quit(1 if failures else 0)

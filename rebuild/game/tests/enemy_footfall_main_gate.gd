extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);game.touch_enabled=true;await process_frame
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(4)
 game._action("chapter_begin");await ticks(10)
 check(game.state=="play","actual Main play state")
 # QA fixture spawn in the existing authored world, production spawn function
 # and actual audio connection; not evidence of completing a story mission.
 var at:Vector3=game.player.global_position+Vector3(0,0,-8.5)
 var actor=game._spawn_enemy("erased",at)
 var witnessed:=false
 for i in 280:
  await physics_frame
  for voice in game.fx.audio_voices:
   if voice.family=="enemy_step":
    witnessed=true
 check(witnessed,"production Main enemy spawn routed footstep to real pooled spatial voice")
 var voice_count:int=game.fx.audio_voices.size()
 check(voice_count<=8,"production pool remains bounded")
 game._release_sector();await ticks(4);game.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("ENEMY_FOOTFALL_MAIN_GATE ",checks-fails,"/",checks)
 quit(0 if fails==0 else 1)

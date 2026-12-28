extends "res://tests/downed_physics_gate.gd"
const Campaign=preload("res://gameplay/campaign.gd")
func write_bad(path:String)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE);if f!=null:f.store_string("{damaged fixture");f.close()
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game.campaign.restart();check(game.campaign.save_at(),"actual initial checkpoint");game.campaign.save_at()
 var safe:="user://downed-verified-fixture.json"
 check(DirAccess.copy_absolute(ProjectSettings.globalize_path(Campaign.SAVE),ProjectSettings.globalize_path(safe))==OK,"test-owned verified recovery copy")
 game._start_chapter();await ticks(8);game._action("chapter_begin");await ticks(30)
 game.player.health=1.0
 var foe:Node3D=game._spawn_enemy("patrol",game.player.global_position+Vector3(0,0,-1.7))
 var waited:=0
 while game.state=="play" and waited<600:
  await physics_frame;waited+=1
 check(game.state=="downed" and game.player.health<=0.0,"actual enemy lethal strike")
 write_bad(Campaign.SAVE);write_bad(Campaign.SAVE+".previous")
 var sha:=FileAccess.get_sha256(Campaign.SAVE);var backup:=FileAccess.get_sha256(Campaign.SAVE+".previous")
 game._action("chapter_begin");await ticks(8)
 check(game.state=="checkpoint_read_error" and game.hud.screen=="notice" and not game.player.active,"retry refuses unreadable on actual downed state")
 check(FileAccess.get_sha256(Campaign.SAVE)==sha and FileAccess.get_sha256(Campaign.SAVE+".previous")==backup,"corrupt files not overwritten")
 game._action("checkpoint_read_back");await ticks(2);check(game.state=="menu","return title without fake recovery")
 check(DirAccess.copy_absolute(ProjectSettings.globalize_path(safe),ProjectSettings.globalize_path(Campaign.SAVE+".previous"))==OK,"actual fixture repairs backup")
 game._action("continue");await ticks(12);check(game.state=="chapter" and game.player.health>0.0,"verified backup restores chapter")
 game._action("chapter_begin");await ticks(35);check(game.state=="play" and game.player.is_on_floor(),"normal active player after recovery")
 game._menu();await ticks(8);game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("DOWNED_CHECKPOINT_READ_GATE ",checks-failures,"/",checks);quit(1 if failures else 0)

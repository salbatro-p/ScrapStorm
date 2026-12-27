extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(ok:bool,what:String)->void:
 checks+=1
 print("CHECK ","PASS " if ok else "FAIL ",what)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 check(not quit_on_go_back,"automatic mobile exit disabled")
 check(int(ProjectSettings.get_setting("display/window/handheld/orientation"))==DisplayServer.SCREEN_SENSOR_LANDSCAPE,"mobile startup permits landscape only, including reverse landscape")
 game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(game.state=="exit_confirm" and game.hud.screen=="exit_confirm","title back asks for explicit exit")
 game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(game.state=="menu","cancel title exit with system back")
 game._action("new_game");await process_frame
 if game.state=="cinematic":game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(game.state=="chapter","back skips opening without exit")
 game._action("chapter_begin");await process_frame;check(game.state=="play","play")
 game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(game.state=="pause" and not game.player.active,"system back pauses instead of quitting")
 game._action("settings");game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);check(game.state=="pause","system back exits settings to pause")
 game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);check(game.state=="play" and game.player.active,"system back resumes")
 game._action("shop");game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);check(game.state=="play","system back exits shop")
 check(game.campaign.has_checkpoint,"checkpoint retained through system back")
 game.queue_free();game=null;await process_frame;OS.delay_msec(700);await process_frame
 print("SYSTEM_BACK_GATE %d/%d"%[checks-failures,checks]);quit(1 if failures else 0)

extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Hud=preload("res://ui/hud.gd")
var checks:=0;var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:failures+=1;printerr("FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func rect(c:Control)->Rect2:
 var t:=c.get_global_transform_with_canvas()
 return Rect2(t*Vector2.ZERO,t*c.size-t*Vector2.ZERO)
func assert_layout(ui:CanvasLayer,label:String)->void:
 var buttons:Array[Rect2]=[]
 for b in ui._buttons:
  if not is_instance_valid(b) or not b.is_visible_in_tree():continue
  var r:=rect(b)
  check(ui._safe_rect.grow(.6).encloses(r),label+" button safe")
  if not b.disabled:check(ui._button_at(r.get_center())==b,label+" actual hit")
  for prior in buttons:check(not prior.intersects(r),label+" no overlap")
  buttons.append(r)
 if ui._hud.has("archive_body"):
  var txt:Label=ui._hud.archive_body
  var font:=txt.get_theme_font("font");var size:=txt.get_theme_font_size("font_size")
  var measured:=font.get_multiline_string_size(txt.text,HORIZONTAL_ALIGNMENT_LEFT,txt.size.x,size)
  check(measured.y<=txt.size.y+1.0 and size>=14,label+" actual shaped body fits")
func run()->void:
 root.size=Vector2i(1280,720)
 var c=Campaign.new();c.restart()
 var game=Main.instantiate();root.add_child(game);await ticks(5)
 var rows:Array=c.archive_entries(game.ECHOES)
 check(rows.size()==1 and str(rows[0].title).contains("Signal 12"),"new game archive no spoilers")
 c.chapter=13;c.ending="wait";c.afterlight_decision="preserve";c.harbor_decision="reserve";c.echoes={"0:signal":true,"5:signal":true,"6:signal":true}
 var before:=c.snapshot()
 rows=c.archive_entries(game.ECHOES)
 check(rows.filter(func(x):return x.category=="story").size()==14,"fourteen available chapter records")
 check(rows.filter(func(x):return x.category=="echo").size()==3,"only genuinely discovered echoes")
 check(rows.filter(func(x):return x.category=="decision").size()==3,"three decisions distinct")
 check(rows.filter(func(x):return x.category=="relic").size()==2,"one new relic per added arc")
 check(c.snapshot()==before,"archive read-only")
 # Exercise multiple aspect ratios and actual Godot Control bounds in both languages.
 var ui=Hud.new();root.add_child(ui);await process_frame;ui.set_touch_controls(true)
 for sz in [Vector2i(720,405),Vector2i(1280,720),Vector2i(1605,720),Vector2i(1920,1080)]:
  root.size=sz;await process_frame
  for lang in ["en","ar"]:
   c.language=lang;ui.set_language(lang)
   ui.show_archive(c.archive_entries(game.ECHOES))
   var per_page:int=ui._archive_page_size()
   var pages:=ceili(14.0/per_page)
   for page in range(pages):
    for j in range(per_page):
     var n:=page*per_page+j
     if n<14:
      ui._dispatch("archive_entry",n);assert_layout(ui,str(sz)+lang+" story "+str(n))
    if page<pages-1:ui._dispatch("archive_next",null)
   for category in ["echo","relic","decision"]:
    ui._dispatch("archive_filter",category)
    assert_layout(ui,str(sz)+lang+category)
   ui.show_pause();assert_layout(ui,str(sz)+lang+" pause")
 ui.queue_free();await process_frame
 game.campaign.restart();game._start_chapter();await ticks(8);game._action("chapter_begin");await ticks(8)
 game._action("pause");var saved:Dictionary=game.campaign.snapshot()
 game._action("archive");await ticks(4)
 check(game.state=="archive" and game.hud.screen=="archive" and not game.player.active,"archive pauses actual world")
 game._system_back();await ticks(4);check(game.state=="pause","Android Back returns to pause, not exit")
 game._action("resume");await ticks(4);check(game.state=="play" and game.campaign.snapshot()==saved,"archive leaves state and save unchanged")
 print("STORY_ARCHIVE_GATE ",checks-failures,"/",checks)
 game.queue_free();await process_frame;OS.delay_msec(500);quit(0 if failures==0 else 1)

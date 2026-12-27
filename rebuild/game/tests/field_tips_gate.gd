extends SceneTree
const Hud=preload("res://ui/hud.gd")
const Campaign=preload("res://gameplay/campaign.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1;print("FAIL ",label)
func rect(c:Control)->Rect2:
 var transform:=c.get_global_transform_with_canvas()
 return Rect2(transform*Vector2.ZERO,transform*c.size-transform*Vector2.ZERO)
func run()->void:
 var screens:=[Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1600,720),Vector2i(2400,1080)]
 for dimension:Vector2i in screens:
  var vp:=SubViewport.new();vp.size=dimension;root.add_child(vp)
  var hud:=Hud.new();vp.add_child(hud)
  for i in range(2):await process_frame
  for language in ["en","ar"]:
   for touch in [true,false]:
    hud.set_language(language);hud.set_touch_controls(touch)
    for index in range(Campaign.CHAPTERS.size()):
     var row:Dictionary=Campaign.CHAPTERS[index]
     var copy:Array=Campaign.FIRST_TOUCH_TIP if index==0 and touch else (Campaign.FIRST_DESKTOP_TIP if index==0 else Campaign.FIELD_TIPS[index])
     var expected:String=copy[1] if language=="ar" else copy[0]
     hud.show_chapter(index+1,row.ar if language=="ar" else row.title,row.body_ar if language=="ar" else row.body,expected)
     await process_frame
     var tip:Label=hud._hud["chapter_tip"]
     var body:Label=hud._hud["chapter_body"]
     var begin:Button
     for b in hud._buttons:
      if b.get_meta("action_name")=="chapter_begin":begin=b;break
     var tag:="%s/%s/%s/%d"%[dimension,language,"touch" if touch else "desktop",index]
     check(tip.text.ends_with(expected),tag+" correct language and platform")
     check(tip.get_visible_line_count()>=tip.get_line_count(),tag+" complete tip line count")
     check(body.get_visible_line_count()>=body.get_line_count(),tag+" complete narrative body")
     check(rect(body).end.y<rect(tip).position.y and rect(tip).end.y<rect(begin).position.y,tag+" no text overlap or button interference")
     var safe:=Rect2(Vector2.ZERO,Vector2(dimension))
     check(safe.grow(1.0).encloses(rect(tip)) and safe.grow(1.0).encloses(rect(begin)),tag+" viewport containment")
     check(not touch or rect(begin).size.x>=48 and rect(begin).size.y>=48,tag+" actual touch target")
     var font:=tip.get_theme_font("font");var glyphs:=true
     for k in tip.text.length():
      var c:=tip.text.unicode_at(k)
      if c>32 and not font.has_char(c):glyphs=false;break
     check(glyphs,tag+" all glyphs present")
  vp.queue_free();await process_frame
 print("FIELD_TIPS_GATE ",checks-fails,"/",checks," screens=",screens.size()*2*2*Campaign.CHAPTERS.size())
 quit(1 if fails else 0)

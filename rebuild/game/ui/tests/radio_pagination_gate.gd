extends "res://ui/tests/ui_gate.gd"
const Main=preload("res://main.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(720,405);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp);witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui);await process_frame
 var rows:Array=[];var report:Array=[]
 for i in Main.RADIO.size():
  var v:Array=Main.RADIO[i];rows.append(["chapter-%d-open"%i,v[0],v[2],v[1],v[3]]);rows.append(["chapter-%d-progress"%i,"ZEZ","زيز",v[4],v[5]])
 for i in Main.ECHOES.size():rows.append(["echo-%d"%i,"ARCHIVE ECHO","صدى الأرشيف",Main.ECHOES[i][0],Main.ECHOES[i][1]])
 for row in Records.RECORDS:rows.append([row.id,row.title,row.ar,row.body,row.body_ar])
 for size:Vector2i in [Vector2i(720,405),Vector2i(1280,720),Vector2i(1600,720)]:
  vp.size=size;await process_frame;ui.set_touch_controls(true)
  for lang in ["en","ar"]:
   ui.set_language(lang);ui.show_game();var sample:=_sample(lang);sample.unlocks={"foldframe":true,"thread":true,"meteor":true,"slow":true};sample.lamp_available=false;ui.update_hud(sample);await process_frame
   for row in rows:
    var text_:String=row[3] if lang=="en" else row[4]
    ui.update_hud({"radio_speaker":row[1] if lang=="en" else row[2],"radio_line":text_,"radio_remaining":20.0,"radio_total":20.0});await process_frame
    var pages:PackedStringArray=ui._radio_pages
    check(" ".join(pages)==" ".join(text_.replace("\n"," ").split(" ",false)),str(size)+"/"+lang+"/"+row[0]+" every word preserved in sequential pages")
    var count:=pages.size()
    for i in count:
     ui.update_hud({"radio_remaining":20.0*(1.0-(float(i)+.25)/count)});await process_frame
     var l:Label=ui._hud.radio_line;var fs:=l.get_theme_font_size("font_size");var lines:=l.get_line_count();var visible:=l.get_visible_line_count()
     report.append({"id":row[0],"lang":lang,"size":str(size),"font":fs,"pixel_size":fs*ui._scale,"lines":lines,"visible":visible,"page":i,"count":count,"text":l.text})
     check(lines<=visible and fs==20 and l.text==pages[i],str(size)+"/"+lang+"/"+row[0]+" full-size actual displayed page "+str(i))
     check(ui._hud.radio_page.text==("%02d/%02d"%[i+1,count] if count>1 else ""),str(size)+"/"+lang+" actual page indicator")
 print("RADIO_PAGINATION_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures)," records=",JSON.stringify(report))
 vp.queue_free();await process_frame;quit(1 if failures else 0)

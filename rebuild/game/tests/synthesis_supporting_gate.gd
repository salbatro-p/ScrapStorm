extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(k:int)->void:
 for i in k:await process_frame
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_COMPLETED_SAVE");var orig:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.epilogue_available(),"earned completed source")
 if not c.epilogue_available():quit(1);return
 var fixture:=c.snapshot()
 fixture.field_records={}
 for row:Dictionary in Records.afterwords():fixture.field_records[row.id]=true
 # Independent specification, not derived from the pointers used by synthesis.
 var pairs:=[["harbor_manifest","harbor_vault","afterword_harbor_berth","The dry ledger","The spare berth"],["cinder_shift","cinder_reserve","afterword_cinder_second","The uncounted shift","A place in the schedule"]]
 for pair in pairs:
  var primary:=Records.find(pair[0]);var secondary:=Records.find(pair[1]);var latest:=Records.find(pair[2])
  check(primary.title==pair[3] and secondary.title==pair[4],"actual authored old artifact identity")
  check(str(latest.body).contains("spare berth") or str(latest.body).contains("extra second"),"actual later motif")
 for decision in ["all_voices","quiet_interval"]:
  for flags in range(16):
   var snap:=fixture.duplicate(true);snap.orison_decision=decision
   for i in range(2):
    if flags&(1<<(i*2)):snap.field_records[pairs[i][0]]=true
    if flags&(1<<(i*2+1)):snap.field_records[pairs[i][1]]=true
   check(c.restore(snap),"valid combination")
   var before:=c.snapshot()
   for lang in ["en","ar"]:
    c.language=lang
    var synthesis:=c.synthesis_record()
    check(synthesis.marks.size()==11 and c.epilogue_complete(),"eleven mandatory marks unchanged")
    var count:=11+int(bool(flags&2))+int(bool(flags&8))
    check(synthesis.traces.size()==count,"only earned additional evidence, count")
    var supported:=0
    for i in range(2):
     var pair:Array=pairs[i];var primary:=Records.find(pair[0]);var secondary:=Records.find(pair[1]);var latest:=Records.resolved(pair[2],decision)
     var title:String=latest.ar if lang=="ar" else latest.title
     var group:Array=synthesis.traces.filter(func(t):return t.new_title==title)
     var p_owned:=bool(flags&(1<<(i*2)));var s_owned:=bool(flags&(1<<(i*2+1)))
     check(group.size()==1+int(s_owned),"independent matching afterword "+str(pair[2]))
     check(not group[0].supporting and group[0].anchor_recovered==p_owned,"primary trace kept and ownership accurate")
     var p_title:String=primary.ar if lang=="ar" else primary.title;var p_body:String=primary.body_ar if lang=="ar" else primary.body
     var s_title:String=secondary.ar if lang=="ar" else secondary.title;var s_body:String=secondary.body_ar if lang=="ar" else secondary.body
     check((group[0].old_title==p_title and group[0].old_body==p_body) if p_owned else (group[0].old_title!=p_title and not group[0].old_body.contains(p_body)),"primary ownership privacy")
     if s_owned:
      supported+=1
      check(group[1].supporting and group[1].anchor_recovered and group[1].old_title==s_title and group[1].old_body==s_body,"exact secondary artifact text")
      check(synthesis.traces.find(group[1])==synthesis.traces.find(group[0])+1,"secondary follows its primary")
     else:
      check(not synthesis.traces.any(func(t):return t.old_title==s_title or t.old_body==s_body),"unearned secondary hidden")
    check(supported==count-11,"no stray extra pages")
   c.language=before.language
   check(c.snapshot()==before,"no change to derived data snapshot")
 # Full actual Main/HUD navigation with both optional pages and read-only save.
 c.language="en"
 var full:=fixture.duplicate(true)
 for pair in pairs:full.field_records[pair[0]]=true;full.field_records[pair[1]]=true
 check(c.restore(full) and c.save_at() and c.save_settings(),"isolated fully recovered fixture")
 var expected:=c.snapshot()
 var game=Main.instantiate();root.add_child(game);await ticks(7);game._action("continue");await ticks(4);game._action("synthesis");await ticks(3);game._action("synthesis_trace");await ticks(3)
 check(game.state=="synthesis_trace" and game.hud._synthesis.traces.size()==13,"actual 13 earned pages")
 for i in range(1,13):
  game._action("synthesis_trace_step",1);await ticks(1)
  check(game.hud._synthesis_trace_index==i,"actual advance "+str(i))
 game._action("synthesis_trace_step",1);check(game.hud._synthesis_trace_index==12,"no wrap")
 game._system_back();await ticks(2)
 check(game.state=="synthesis","actual Android return")
 var disk:=Campaign.new();check(disk.load_at() and disk.snapshot()==expected,"no save/currency writes")
 check(FileAccess.get_sha256(source)==orig,"original untouched")
 var incomplete:=full.duplicate(true);incomplete.field_records.erase("afterword_orison_reply")
 check(c.restore(incomplete) and c.synthesis_record().is_empty(),"no premature synthesis even with supplementary records")
 game.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("SUPPORTING_TRACES_GATE ",n-fails.size(),"/",n," failures=",fails);quit(0 if fails.is_empty() else 1)

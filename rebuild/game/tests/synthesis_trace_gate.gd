extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
var game
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(k:int)->void:
 for i in k:await process_frame
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_COMPLETED_SAVE");var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.epilogue_available(),"earned completed source")
 if not c.epilogue_available():quit(1);return
 var rows:=Records.afterwords()
 # A separate UI/transaction fixture fills recovered flags to exercise both
 # known and unknown old anchors. Actual physical collection is tested by
 # epilogue_records_gate, not implied by this fixture.
 var fixture:=c.snapshot()
 fixture.field_records={}
 for i in range(rows.size()):
  fixture.field_records[rows[i].id]=true
  if i%2==0:fixture.field_records[rows[i].anchor_record]=true
 check(c.restore(fixture) and c.save_at() and c.save_settings(),"isolated mixed discovery fixture")
 var expected:=c.snapshot();var synthesis:=c.synthesis_record()
 check(c.epilogue_complete() and synthesis.traces.size()==11,"actual complete trace data")
 for i in range(rows.size()):
  var row:Dictionary=rows[i];var trace:Dictionary=synthesis.traces[i];var old:=Records.find(row.anchor_record);var latest:=Records.resolved(row.id,c.orison_decision)
  check(trace.new_title==latest.title and trace.new_body==latest.body,"actual earned afterword text "+str(i))
  if i%2==0:
   check(trace.anchor_recovered and trace.old_title==old.title and trace.old_body==old.body,"owned earlier clue exact "+str(i))
  else:
   check(not trace.anchor_recovered and trace.old_title!=old.title and not trace.old_body.contains(old.body) and not trace.old_body.contains(old.title),"unknown earlier clue not exposed "+str(i))
 game=Main.instantiate();root.add_child(game);await ticks(6);game._action("continue");await ticks(4);game._action("synthesis");await ticks(3)
 game._action("synthesis_trace");await ticks(3)
 check(game.state=="synthesis_trace" and game.hud.screen=="synthesis_trace" and game.hud._synthesis_trace_index==0,"actual trace opens from payoff")
 for i in range(1,11):
  game._action("synthesis_trace_step",1);await ticks(1)
  check(game.hud._synthesis_trace_index==i,"actual next page "+str(i))
 game._action("synthesis_trace_step",1);check(game.hud._synthesis_trace_index==10,"last bound")
 game._action("synthesis_trace_step",-1);check(game.hud._synthesis_trace_index==9,"previous page")
 game._system_back();await ticks(2)
 check(game.state=="synthesis" and game.hud.screen=="synthesis","Android back to synthesis")
 game._system_back();await ticks(2)
 check(game.state=="ending_done" and game.hud.screen=="orison_review","Android back to review")
 var disk:=Campaign.new();check(disk.load_at() and disk.snapshot()==expected,"trace view makes no save or reward changes")
 check(FileAccess.get_sha256(source)==original,"original earned checkpoint preserved")
 c.language="ar";var arabic:=c.synthesis_record()
 for i in range(rows.size()):
  var row:Dictionary=rows[i];var old:=Records.find(row.anchor_record);var latest:=Records.resolved(row.id,c.orison_decision);var trace:Dictionary=arabic.traces[i]
  check(trace.new_title==latest.ar and trace.new_body==latest.body_ar,"Arabic afterword "+str(i))
  if i%2==0:check(trace.old_title==old.ar and trace.old_body==old.body_ar,"Arabic old owned clue "+str(i))
  else:check(not trace.old_body.contains(old.body_ar) and trace.old_title!=old.ar,"Arabic no hidden earlier record "+str(i))
 var incomplete:=expected.duplicate(true);incomplete.field_records.erase(rows[10].id)
 check(c.restore(incomplete) and c.synthesis_record().is_empty(),"no trace data until all eleven")
 game.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("SYNTHESIS_TRACE_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)

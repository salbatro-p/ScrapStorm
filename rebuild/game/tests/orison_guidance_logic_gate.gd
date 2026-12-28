extends SceneTree
const Guide=preload("res://gameplay/orison_guidance.gd")
const Rooms=preload("res://world/orison_receivers.gd")
var n:=0;var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;if not ok:failures.append(label);print("CHECK FAIL ",label)
func run()->void:
 for index in range(3):
  var room:Dictionary=Rooms.ROOMS[index].duplicate(true);room.crossing=Vector3(0,.015,float(room.z)-6.8)
  var before:=room.duplicate(true)
  for ar in [false,true]:
   for state in ["idle","recording","ready","playing"]:
    for opened in [false,true]:
     for lifting in [false,true]:
      for inside in [false,true]:
       var q:=Guide.resolve(room.start,inside,state,room,opened,lifting,ar)
       var id:String="lift" if lifting else ("cross" if opened else ("court" if not inside else state))
       var at:Vector3=room.crossing if lifting or opened else (room.start if not inside else (room.b if state in ["ready","playing"] else (room.via[0] if not room.via.is_empty() else room.a)))
       check(q.at==at,"exact target "+str(index)+"/"+id)
       check(q.objective==Guide.PROMPTS[id][1 if ar else 0] and q.label==Guide.PROMPTS[id][3 if ar else 2],"exact localized cue "+id)
   var retry:=Guide.resolve(room.a,true,"idle",room,false,false,ar)
   check(retry.at==(room.via[0] if not room.via.is_empty() else room.start),"safe restart corner")
   if not room.via.is_empty():
    var left:=Guide.resolve(room.via[0],true,"recording",room,false,false,ar)
    check(left.at==room.a,"clear corner guides to cyan")
  check(room==before,"authoritative room data unchanged")
 print("ORISON_GUIDANCE_LOGIC ",n-failures.size(),"/",n," failures=",JSON.stringify(failures));quit(1 if failures else 0)

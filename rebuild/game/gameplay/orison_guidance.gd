extends RefCounted
## Read-only navigation semantics for Counterpart. This module deliberately has
## no access to the scene, input, physics, energy, save data or receiver state.
## Main supplies measured world facts; the HUD gets one localized instruction.
const PROMPTS={
 "lift":["Wait for the seal to lift","انتظر ارتفاع الختم","SEAL","الختم"],
 "cross":["Walk through the open seal","اعبر الختم المفتوح سيراً","CROSS","اعبر"],
 "court":["Enter the receiver court","ادخل ساحة المستقبل","COURT","الساحة"],
 "recording":["Reach cyan pad · wait for recording to finish","بلغ الفيروزي · انتظر انتهاء التسجيل","CYAN","الفيروزي"],
 "ready":["REPLAY (18 charge) · reach ivory pad","أعد الأثر (١٨ شحنة) · بلغ العاجي","IVORY","العاجي"],
 "playing":["Stand on ivory until the seal opens","قف على العاجي حتى ينفتح الختم","IVORY","العاجي"],
 "restart":["Step back to record a path","تراجع قليلاً لتسجل مساراً","START","البداية"],
 "idle":["RECORD · walk to cyan pad","سجّل · امشِ إلى الفيروزي","CYAN","الفيروزي"],
}
static func _cue(id:String,target:Vector3,ar:bool)->Dictionary:
 var strings:Array=PROMPTS[id]
 return {"at":target,"objective":strings[1 if ar else 0],"label":strings[3 if ar else 2]}
static func resolve(pos:Vector3,inside:bool,state:String,room:Dictionary,opened:bool,lifting:bool,ar:bool)->Dictionary:
 var crossing:Vector3=room.crossing
 if lifting:return _cue("lift",crossing,ar)
 if opened:return _cue("cross",crossing,ar)
 var start:Vector3=room.start
 if not inside:return _cue("court",start,ar)
 var cyan:Vector3=room.a
 var ivory:Vector3=room.b
 var via:Array=room.get("via",[])
 var corner:Vector3=start if via.is_empty() else via[0]
 var cyan_route:=cyan
 if not via.is_empty() and pos.z>=corner.z-.5 and pos.x>corner.x+.55:cyan_route=corner
 match state:
  "recording":return _cue("recording",cyan_route,ar)
  "ready":return _cue("ready",ivory,ar)
  "playing":return _cue("playing",ivory,ar)
  _:
   var near_cyan:=Vector2(pos.x-cyan.x,pos.z-cyan.z).length()<1.25
   if near_cyan:
    var restart:Vector3=via[0] if not via.is_empty() and pos.z<corner.z-.55 else start
    return _cue("restart",restart,ar)
   return _cue("idle",cyan_route,ar)

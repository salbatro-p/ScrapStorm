extends RefCounted
## Original final-chamber shot plan. World coordinates are authored against
## OrisonFinal's real 24 m wide chamber and the central rear signal bulkhead.
const DURATION:=9.0
const REDUCED_DURATION:=5.0
const CENTER:=Vector3(0,3.95,-19.12)
const ALL_POSES:=[Vector3(2.8,2.9,-10.4),Vector3(-2.4,2.75,-12.4),Vector3(1.2,3.15,-13.4)]
const QUIET_POSES:=[Vector3(-2.6,2.5,-10.6),Vector3(1.2,2.8,-12.5),Vector3(0,3.3,-13.8)]
const TEXT_EN={
 "all_voices":["THE REPLY IS NOT A COMMAND","SEVEN RECORDS · ONE CONVERSATION","EVERY VOICE MAY ANSWER","SIGNAL 12 · STILL LISTENING"],
 "quiet_interval":["THE REPLY IS NOT A COMMAND","PROTECTED LISTENING INTERVAL","NO ANSWER UNTIL WE UNDERSTAND","SIGNAL 12 · STILL LISTENING"]}
const TEXT_AR={
 "all_voices":["الرد ليس أمراً","سبعة سجلات · حوار واحد","لكل صوت حق الرد","الإشارة ١٢ · ما زلنا نستمع"],
 "quiet_interval":["الرد ليس أمراً","فترة استماع محمية","لا إجابة قبل أن نفهم","الإشارة ١٢ · ما زلنا نستمع"]}
static func pose(choice:String,t:float,reduced:bool)->Dictionary:
 var p:=clampf(t,0.0,1.0)
 var positions:Array=QUIET_POSES if choice=="quiet_interval" else ALL_POSES
 var eye:Vector3
 if reduced:eye=Vector3(0,3.0,-12.0)
 elif p<.52:eye=positions[0].lerp(positions[1],smoothstep(0.0,.52,p))
 else:eye=positions[1].lerp(positions[2],smoothstep(.52,1.0,p))
 var look:=Vector3(0,2.9,-18.7)
 if not reduced:look=Vector3(0,2.25,-17.8).lerp(Vector3(0,3.68,-19.1),smoothstep(.15,1.0,p))
 return {"transform":Transform3D(Basis.IDENTITY,eye).looking_at(look,Vector3.UP),"look":look,"fov":60.0 if reduced else lerpf(64.0,58.0,smoothstep(0.0,1.0,p))}
static func caption(choice:String,lang:String,t:float)->String:
 var selected:="quiet_interval" if choice=="quiet_interval" else "all_voices"
 var table:Dictionary=TEXT_AR if lang=="ar" else TEXT_EN
 return table[selected][clampi(int(clampf(t,0.0,.999999)*4),0,3)]
static func title(lang:String)->String:
 return "أوريسون // الرد" if lang=="ar" else "ORISON // THE REPLY"

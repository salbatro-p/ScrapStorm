extends RefCounted
## Return shots are authored in the live sector, never a baked movie. Each
## approach ends on the actual selected player camera; accessibility keeps a
## static shot. QA samples the swept camera volume against native colliders.
const DURATION:=4.8
const REDUCED_DURATION:=1.6
const SHOTS=[
 {"start":Vector3(3.6,4.8,-1.5),"mid":Vector3(-2.4,2.7,-1.6),"look":Vector3(0,3.8,-19),"en":"THE CITY REMEMBERS","ar":"تتذكر المدينة"},
 {"start":Vector3(-4.0,5.5,-2.0),"mid":Vector3(1.5,2.7,-1.8),"look":Vector3(-13,4,-21),"en":"THE FOUNDRY IS STILL AWAKE","ar":"لا يزال المسبك مستيقظاً"},
 {"start":Vector3(4,5.0,-2.8),"mid":Vector3(-1.5,3.1,-1.0),"look":Vector3(0,3,-18),"en":"BENEATH THE QUIET ICE","ar":"تحت الجليد الصامت"},
 {"start":Vector3(-2.2,3.3,-1.0),"mid":Vector3(1.8,2.5,-1.2),"look":Vector3(0,1.7,-23),"en":"THE DEPTHS HOLD THEIR BREATH","ar":"تحبس الأعماق أنفاسها"},
 {"start":Vector3(4.1,6.8,-1.5),"mid":Vector3(-2.0,3.0,-2.5),"look":Vector3(0,7,-20),"en":"THE STARS HAVE NOT MOVED","ar":"لم تتحرك النجوم"},
 {"start":Vector3(-4.2,6.2,-1.4),"mid":Vector3(2.0,3.3,-1.5),"look":Vector3(-14,3.5,-22),"en":"THE WITNESSES ARE WAITING","ar":"ينتظر الشهود"},
 {"start":Vector3(4.2,7.0,-1.5),"mid":Vector3(-2.4,3.7,-2.0),"look":Vector3(0,2.5,-26),"en":"THE TIDE HAS LEFT A TRACE","ar":"ترك المد أثراً"},
 {"start":Vector3(-4.0,7.8,-1.6),"mid":Vector3(2.5,4.2,-2.0),"look":Vector3(0,4,-31),"en":"THE MAP IS NOT THE TERRITORY","ar":"الخريطة ليست الأرض"},
 {"start":Vector3(4.7,8.0,-2.0),"mid":Vector3(-2.1,3.6,-2.2),"look":Vector3(0,4.5,-30),"en":"THE ENGINE KEEPS ITS OWN TIME","ar":"للمحرك توقيته الخاص"},
 {"start":Vector3(5.2,7.6,-2.0),"mid":Vector3(-2.0,3.3,-2.1),"look":Vector3(-10,3,-31),"en":"THE SHAPE OF A CHOICE","ar":"شكل الاختيار"},
 {"start":Vector3(-4.8,3.0,2.0),"mid":Vector3(2.2,2.4,1.4),"look":Vector3(-4.0,2.4,-6.2),"en":"THE REPLY IS STILL WAITING","ar":"لا يزال الرد ينتظر"}
]
static func pose(sector:int,anchor:Vector3,view:Transform3D,t:float,reduced:bool)->Dictionary:
 var row:Dictionary=SHOTS[clampi(sector,0,SHOTS.size()-1)]
 var target:Vector3=anchor+row.look
 var eye:Vector3=anchor+row.start
 if reduced:
  return {"transform":Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP),"blend":0.0}
 if t<.70:
  eye=anchor+(row.start as Vector3).lerp(row.mid,smoothstep(0.0,.70,t))
  return {"transform":Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP),"blend":0.0}
 var b:=smoothstep(.70,1.0,t)
 var mid:=Transform3D(Basis.IDENTITY,anchor+row.mid).looking_at(target,Vector3.UP)
 return {"transform":mid.interpolate_with(view,b),"blend":b}
static func caption(sector:int,lang:String,t:float)->String:
 var row:Dictionary=SHOTS[clampi(sector,0,SHOTS.size()-1)]
 return str(row.ar if lang=="ar" else row.en) if t<.5 else ("استعد السجلات الفائتة · استكشاف حر" if lang=="ar" else "Recover lost records · Free exploration")

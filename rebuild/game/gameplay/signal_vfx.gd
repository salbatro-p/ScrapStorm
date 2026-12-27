extends Node3D
## Original bounded effect compositor. No collision/gameplay modifications.
## One pooled mesh submission per arc or wave; all filament layers share a surface.
const RIBBON=preload("res://assets/effects/spark_ribbon.gdshader")
const WAVE=preload("res://assets/effects/signal_wave.gdshader")
const CAPACITY:=12
const FORMS:={"pulse":0,"magnet":1,"shield":2,"slow":3,"meteor":4}
var profile:="balanced"
var slots:Array[Dictionary]=[]
var sequence:=0
var rng:=RandomNumberGenerator.new()
var plane:PlaneMesh

func _ready()->void:
 rng.seed=0x73F12
 plane=PlaneMesh.new()
 plane.size=Vector2(2,2)
 for i in range(CAPACITY):
  var mesh:=MeshInstance3D.new()
  mesh.name="SignalBurst_%02d"%i
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mesh.hide();add_child(mesh)
  var arc_mat:=ShaderMaterial.new();arc_mat.shader=RIBBON
  var wave_mat:=ShaderMaterial.new();wave_mat.shader=WAVE
  slots.append({"node":mesh,"arc":arc_mat,"wave":wave_mat,"duration":0.0,"elapsed":0.0,"kind":"","priority":0,"sequence":0})

func _take(priority:int)->Dictionary:
 var best:=INF
 var chosen:Dictionary={}
 for entry in slots:
  if entry.duration<=0.0:
   chosen=entry;break
  if int(entry.priority)>priority:continue
  # Prefer evicting old, lower-priority embellishments before the player arc.
  var score:=float(entry.priority)*1000000.0+float(entry.sequence)
  if score<best:best=score;chosen=entry
 if chosen.is_empty():return chosen
 sequence+=1
 chosen.sequence=sequence;chosen.priority=priority;chosen.elapsed=0.0
 return chosen

func _tube(st:SurfaceTool,a:Vector3,b:Vector3,r_a:float,r_b:float,c_a:Color,c_b:Color,sides:int=5)->void:
 var d:Vector3=b-a
 if d.length_squared()<0.0000001:return
 var axis:=d.normalized()
 var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<0.96 else axis.cross(Vector3.RIGHT).normalized()
 var up:=axis.cross(side).normalized()
 for i in range(sides):
  var t0:=TAU*float(i)/float(sides);var t1:=TAU*float(i+1)/float(sides)
  var n0:=cos(t0)*side+sin(t0)*up;var n1:=cos(t1)*side+sin(t1)*up
  var a0:=a+n0*r_a;var a1:=a+n1*r_a
  var b0:=b+n0*r_b;var b1:=b+n1*r_b
  for pair in [[a0,c_a],[b0,c_b],[b1,c_b],[a0,c_a],[b1,c_b],[a1,c_a]]:
   st.set_color(pair[1]);st.add_vertex(pair[0])

func _path(st:SurfaceTool,points:Array[Vector3],radius:float,col:Color,halo:bool=false)->void:
 for i in range(points.size()-1):
  var taper:=1.0-0.36*float(i)/float(points.size()-1)
  _tube(st,points[i],points[i+1],radius*taper,radius*(taper-0.04),col,col,4 if halo else 5)

func arc(a:Vector3,b:Vector3,color:Color)->void:
 var delta:=b-a
 var length:=delta.length()
 if length<0.10:return
 var slot:=_take(3)
 if slot.is_empty():return
 var axis:=delta/length
 var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<0.95 else axis.cross(Vector3.RIGHT).normalized()
 var up:=axis.cross(side).normalized()
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var pts:Array[Vector3]=[Vector3.ZERO]
 var segments:=7
 for i in range(1,segments):
  var t:=float(i)/float(segments)
  var width:=minf(0.22,length*0.075)*sin(t*PI)
  pts.append(delta*t+side*rng.randf_range(-width,width)+up*rng.randf_range(-width*.6,width*.6))
 pts.append(delta)
 # Colored corona, copper/electric spine, and a tapered ivory-hot needle.
 _path(st,pts,0.10,Color(color,0.14),true)
 _path(st,pts,0.040,Color(color,0.82))
 var main:Array[Vector3]=[Vector3.ZERO,delta]
 _path(st,main,0.026,Color(1.0,0.98,0.88,0.9))
 var branches:=1 if profile=="performance" else 2
 for branch in range(branches):
  var branch_path:Array[Vector3]=[Vector3.ZERO]
  var sign_:=1.0 if branch==0 else -1.0
  for i in range(1,5):
   var t:=float(i)/5.0
   var width:=minf(0.34,length*.13)*sin(PI*t)
   branch_path.append(delta*t+side*(width*sign_+rng.randf_range(-.09,.09))+up*rng.randf_range(-width*.8,width*.8))
  branch_path.append(delta)
  _path(st,branch_path,0.016,Color(color,0.68))
 # Directional impact streaks flow back from the contact instead of passing through it.
 var sparks:=6 if profile=="performance" else 12
 for i in range(sparks):
  var direction:=(-axis*0.55+side*rng.randf_range(-1.0,1.0)+up*rng.randf_range(-1.0,1.0)).normalized()
  var start:=delta+direction*0.045
  var end:=delta+direction*rng.randf_range(.18,.62)
  _tube(st,start,end,0.019,0.003,Color(1.0,0.92,.68,.88),Color(color,.32),3)
 var node:MeshInstance3D=slot.node
 node.global_transform=Transform3D(Basis.IDENTITY,a)
 node.mesh=st.commit();node.material_override=slot.arc
 slot.arc.set_shader_parameter("intensity",1.0)
 slot.kind="arc";slot.duration=0.25;node.show()

func wave(at:Vector3,radius:float,color:Color,form:String,duration:float)->void:
 if radius<=0.0 or duration<=0.0 or not FORMS.has(form):return
 var slot:=_take(2)
 if slot.is_empty():return
 var node:MeshInstance3D=slot.node
 node.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3(radius,1,radius)),at+Vector3.UP*0.14)
 node.mesh=plane;node.material_override=slot.wave
 slot.wave.set_shader_parameter("tint",color);slot.wave.set_shader_parameter("phase",0.0);slot.wave.set_shader_parameter("form",FORMS[form])
 slot.kind=form;slot.duration=duration;node.show()

func active_count()->int:
 var count:=0
 for slot in slots:
  if slot.duration>0.0:count+=1
 return count

func _process(dt:float)->void:
 for slot in slots:
  if slot.duration<=0.0:continue
  slot.elapsed+=dt
  var t:=clampf(float(slot.elapsed)/float(slot.duration),0.0,1.0)
  if t>=1.0:
   slot.duration=0.0;slot.kind="";slot.node.hide();slot.node.mesh=null;slot.node.material_override=null
   continue
  if slot.kind=="arc":slot.arc.set_shader_parameter("intensity",pow(1.0-t,1.6))
  else:slot.wave.set_shader_parameter("phase",t)

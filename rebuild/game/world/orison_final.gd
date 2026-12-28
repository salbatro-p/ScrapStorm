extends "res://world/orison_receivers.gd"
## Chapter 22: physical screening chamber. The guardian is separated until
## the actual paired receivers authorize the listening channel.
signal ward_opened
const START:=Vector3(0,.015,13)
const CYAN:=Vector3(-3.2,.015,7.2)
const IVORY:=Vector3(3.2,.015,7.2)
const BOSS:=Vector3(0,.015,-11.5)
const EXTRACTION:=Vector3(0,.015,-17.5)
var final_pair:RefCounted
var ward_released:=false
var ward_passed:=false
func _build()->void:
 var slab:=solid(Vector3(0,-.25,-2.0),Vector3(24,.5,36),"floor");slab.get_child(1).hide()
 box(Vector3(0,-.25,7.5),Vector3(24,.5,17),"floor0")
 box(Vector3(0,-.25,-10.5),Vector3(24,.5,19),"floor2")
 for side in [-1,1]:
  solid(Vector3(12*side,2.6,-2),Vector3(.5,5.2,36),"wall")
  solid(Vector3(7*side,2.1,-1),Vector3(10,4.2,.58),"wall")
  box(Vector3(2.1*side,2.25,-.65),Vector3(.48,4.5,.42),"brass")
  for z in [-7.3,-13.3]:
   solid(Vector3(5.0*side,1.35,z),Vector3(1.8,2.7,2.8),"wall")
   box(Vector3(5.0*side,2.81,z),Vector3(1.85,.20,2.85),"brass")
  # High opposing ears of the antenna spine don't enter the movement volume.
  for i in 7:
   var z:float=-4.0-float(i)*1.9
   beam(Vector3(11.7*side,4.9,z),Vector3(2.0*side,5.5,z),.12,"ivory")
  box(Vector3(11.68*side,.64,-2),Vector3(.12,.10,34),"signal")
 solid(Vector3(0,2.6,16),Vector3(24,5.2,.5),"wall")
 solid(Vector3(0,2.6,-20),Vector3(24,5.2,.5),"wall")
 solid(Vector3(0,4.7,-1),Vector3(4.2,1.1,.58),"ivory")
 var door:=StaticBody3D.new();door.collision_layer=1;door.collision_mask=0;add_child(door);door.position=Vector3(0,2.05,-1);doors.append(door)
 var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(4.2,4.1,.46);col.shape=sh;door.add_child(col);door_shapes.append(col)
 var art:=Node3D.new();door.add_child(art);door_visuals.append(art)
 box(Vector3.ZERO,Vector3(4.2,4.1,.46),"ivory",art)
 for slat in 9:box(Vector3(-1.78+float(slat)*.445,0,.26),Vector3(.10,3.85,.10),"dark",art)
 for y in [-1.75,1.75]:box(Vector3(0,y,.30),Vector3(4.05,.25,.12),"brass",art)
 lamps.append(box(Vector3(0,4.1,-.63),Vector3(1.6,.12,.12),"closed"))
 receiver_lamps.append([pad(CYAN,true),pad(IVORY,false)])
 receiver_art(CYAN,true);receiver_art(IVORY,false)
 var segments:Array=[]
 for k in 6:segments.append(box(Vector3(-.95+k*.38,3.7,-.63),Vector3(.27,.10,.11),"dark"))
 indicators.append(segments)
 final_pair=Pair.new()
 # Relay rim lives on the actual rear bulkhead, not in the fight camera.
 for radius in [2.0,1.65,1.25]:
  ring(Vector3(0,3.95,-19.40),radius,radius-.11,"brass",Vector3(PI/2,0,0))
 ring(Vector3(0,3.95,-19.40),.95,.79,"signal",Vector3(PI/2,0,0))
 for side in [-1,1]:
  beam(Vector3(side*3.7,5.15,-19.28),Vector3(side*1.9,3.20,-19.40),.15,"ivory")
func active_region()->Rect2:return Rect2(-11.55,-.70,23.1,16.0)
func tick(dt:float,enabled:bool,actor:CharacterBody3D,power:RefCounted)->void:
 if not enabled or not is_instance_valid(actor):return
 if ward_released:
  if not ward_passed and door_shapes[0].disabled and actor.is_on_floor() and absf(actor.global_position.x)<1.75 and actor.global_position.z<-1.72:
   ward_passed=true;crossed.emit(0)
  return
 var released:bool=final_pair.tick(dt,true,actor,power,CYAN,IVORY)
 var p:=actor.global_position
 var state:=Vector2i(1 if power.projection_at(CYAN,.65) else 0,1 if actor.is_on_floor() and absf(p.y-IVORY.y)<.25 and Vector2(p.x-IVORY.x,p.z-IVORY.z).length()<.65 else 0)
 if state!=receiver_states[0]:
  receiver_states[0]=state
  for i in 2:receiver_lamps[0][i].material_override=materials.signal if state[i] else materials.dark
 var level:=6 if released else clampi(floori(float(final_pair.held)/.85*6),0,6)
 if level!=indicator_levels[0]:
  indicator_levels[0]=level
  for j in 6:indicators[0][j].material_override=materials.signal if j<level else materials.dark
 if released:
  ward_released=true;opened[0]=true
  var tw:=create_tween();tw.tween_property(door_visuals[0],"position:y",4.5,.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
  tw.tween_callback(func():door_shapes[0].set_deferred("disabled",true);lamps[0].material_override=materials.signal;ward_opened.emit())

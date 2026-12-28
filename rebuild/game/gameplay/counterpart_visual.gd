extends Node3D
## Pure presentation, no collision/attack/loot groups. Actual original Saqr
## silhouette/animations with 5,134 triangles and fifteen rigid surfaces.
const PROJECTOR=preload("res://assets/effects/counterpart_projection.gdshader")
const MODEL="res://assets/characters/counterpart_projection.glb"
var model:Node3D
var animation:AnimationPlayer
var material:ShaderMaterial
var current_clip:=""
var requested_rate:=1.0
var paused:=false
var ready_ok:=false
func _ready()->void:
 var packed:=load(MODEL) as PackedScene if ResourceLoader.exists(MODEL) else null
 if packed==null:return
 model=packed.instantiate() as Node3D;add_child(model)
 material=ShaderMaterial.new();material.shader=PROJECTOR
 for part in model.find_children("*","MeshInstance3D",true,false):
  part.material_override=material;part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 animation=_find_animation(model)
 if animation:
  for name in animation.get_animation_list():
   if str(name).to_lower().ends_with("idle") or str(name).to_lower().ends_with("walk"):animation.get_animation(name).loop_mode=Animation.LOOP_LINEAR
  ready_ok=true;set_motion(0.0)
func _find_animation(n:Node)->AnimationPlayer:
 if n is AnimationPlayer:return n
 for child in n.get_children():
  var result:=_find_animation(child)
  if result:return result
 return null
func set_motion(speed:float)->void:
 if not is_instance_valid(animation):return
 var clip:="Walk" if speed>.18 else "Idle"
 var found:=""
 for name in animation.get_animation_list():
  if str(name).to_lower().ends_with(clip.to_lower()):found=str(name);break
 if found.is_empty():return
 requested_rate=clampf(speed/4.8,.55,1.35) if clip=="Walk" else 1.0
 if current_clip!=found:current_clip=found;animation.play(found,.11)
 var desired:=0.0 if paused else requested_rate
 if not is_equal_approx(animation.speed_scale,desired):animation.speed_scale=desired
func set_playback_paused(value:bool)->void:
 if paused==value:return
 paused=value
 if is_instance_valid(animation):animation.speed_scale=0.0 if value else requested_rate
func set_reduced_motion(value:bool)->void:
 if is_instance_valid(material):material.set_shader_parameter("motion_gain",0.0 if value else 1.0)

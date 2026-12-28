extends RefCounted
## Compatibility pipeline preparation. Draw only the production effect
## materials in the actual primary viewport behind the opaque loading screen.
## No actor, gameplay damage, sound playback, loot or persistence.
const Fx=preload("res://gameplay/effects.gd")
const Shield=preload("res://assets/effects/shield_lattice.gdshader")
var prepared:=false
var diagnostic_enabled:=false
var running:=false
var last_report:Dictionary={}
static func eligible(profile:String,method:String,display:String,mobile_or_web:bool)->bool:
 return profile=="performance" and method=="gl_compatibility" and display!="headless" and mobile_or_web
func should_prepare(profile:String)->bool:
 return diagnostic_enabled and not prepared and not running and eligible(profile,RenderingServer.get_current_rendering_method(),DisplayServer.get_name(),OS.has_feature("android") or OS.has_feature("web"))
func _make_effects(stage:Node3D,camera:Camera3D)->void:
 var fx:=Fx.new();fx.graphics_profile="performance";stage.add_child(fx)
 fx.set_process(false);fx.signal_vfx.set_process(false)
 var origin:=camera.global_position
 var front:=-camera.global_transform.basis.z
 var right:=camera.global_transform.basis.x
 var up:=camera.global_transform.basis.y
 var center:=origin+front*3.0
 # Draw the exact production attack materials into the same primary
 # viewport and lighting context, behind the opaque loading UI.
 fx.arc(origin+front*1.4-right*.4,center+right*.7,Color("#ffd58a"))
 fx.signal_wave(center-up*.65,2.4,Color("#e1a24c"),"pulse",.68)
 fx.pop(center-right*.8,Color("#e1a24c"),.9)
 fx.signal_wave(center+right*.65-up*.65,1.7,Color("#5cbbff"),"shield",.45)
 fx.update_magnetic_tether(origin+front*1.6+right*.6,center+up*.5,true)
 var n:=MeshInstance3D.new();var mesh:=SphereMesh.new();mesh.radius=1.25;mesh.height=2.5;mesh.radial_segments=24;mesh.rings=12;n.mesh=mesh
 var mat:=ShaderMaterial.new();mat.shader=Shield;n.material_override=mat;n.position=center+front*.8;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;stage.add_child(n)
func prepare(parent:Node,profile:String,camera:Camera3D=null)->Dictionary:
 if not should_prepare(profile) or not is_instance_valid(parent) or not parent.is_inside_tree() or not is_instance_valid(camera) or parent.get_viewport().get_camera_3d()!=camera:return {"prepared":false,"reason":"not_eligible_or_already_prepared"}
 running=true
 var t:=Time.get_ticks_usec()
 var stage:=Node3D.new();stage.name="TransientVfxWarmup";parent.add_child(stage)
 _make_effects(stage,camera)
 var frames:=0
 for i in 3:
  await RenderingServer.frame_post_draw
  if not is_instance_valid(stage) or not is_instance_valid(parent):running=false;return {"prepared":false,"reason":"scene_released"}
  frames+=1
 # Report only actual rendered frames and measured time, not driver compilation
 # success, because the driver does not expose reliable per-shader completion.
 var ms:=float(Time.get_ticks_usec()-t)/1000.0
 parent.remove_child(stage);stage.queue_free()
 await parent.get_tree().process_frame
 prepared=true;running=false
 last_report={"prepared":true,"frames":frames,"warm_ms":ms,"profile":profile,"render_method":RenderingServer.get_current_rendering_method(),"same_viewport":true}
 return last_report.duplicate()

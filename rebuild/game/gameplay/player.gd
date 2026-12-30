extends CharacterBody3D
signal hurt(amount:float)
signal hurt_direction(source:Vector3, shielded:bool)
signal downed
signal perspective_changed(mode:String)
signal footfall(sprinting:bool)
const FoldWrist=preload("res://gameplay/foldframe_wrist.gd")
const TppCastPose=preload("res://gameplay/tpp_cast_pose.gd")
var cast_pose:=TppCastPose.new()
const FoldPose=preload("res://gameplay/foldframe_pose.gd")
const Foldframe=preload("res://gameplay/foldframe.gd")
const Budget=preload("res://gameplay/render_budget.gd")
const HERO_PATH:="res://assets/characters/hero.glb"
const GEAR_FULL:="res://assets/characters/hero_gauntlet.glb"
const GEAR_MOBILE:="res://assets/characters/hero_gauntlet_mobile.glb"
const WALK:=5.3
const RUN:=8.0
var health:=100.0
var max_health:=100.0
var energy:=100.0
var max_energy:=100.0
var energy_recovery:=11.0
var active:=false
var camera_mode:="fpp"
var camera_blend:=0.0
var camera_transition:=1.0
var camera_from:=0.0
var camera_target:=0.0
const CAMERA_TRANSITION_SECONDS:=0.38
var input_lock:=false
var look_multiplier:=1.0
var reduced_motion:=false
var touch_move:=Vector2.ZERO
var touch_sprint:=false
var flight_tier:=1
var flight_allowed:=false
var flight_left:=0.0
var flight_cooldown:=0.0
var flight_origin_y:=0.0
var module_switch_left:=0.0
var equipped_module:="arc"
var pending_module:="arc"
const MODULE_COLORS={"arc":Color("#ffd58a"),"pulse":Color("#e1a24c"),"shield":Color("#5cbbff"),"slow":Color("#b9a9ff"),"plasma":Color("#ff739d"),"thread":Color("#c5abff"),"meteor":Color("#ff713b")}
const MODULE_SWITCH_SECONDS:=.48
# Owned by this player only. The imported material remains untouched.
var _module_lens_cache:Dictionary={}
var module_lens_allocations:=0

func begin_module_switch(kind:String)->void:
 if not MODULE_COLORS.has(kind):return
 pending_module=kind;module_switch_left=MODULE_SWITCH_SECONDS
 if camera_mode=="tpp":_play_clip(["Attack","attack","Hit"])

# Each model already has an independent authored emissive lens surface.
# Swap the material per actor; never mutate a GLB Resource shared with NPCs.
func apply_module_lens()->void:
 var live_sources:Dictionary={}
 for group in [gear_model,hero_actor]:
  if not is_instance_valid(group):continue
  for item in group.find_children("*","MeshInstance3D",true,false):
   if item.mesh==null or (group==hero_actor and not str(item.name).contains("Forearm")):continue
   for surface in item.mesh.get_surface_count():
    var m:=item.mesh.surface_get_material(surface) as BaseMaterial3D
    if m==null or not m.resource_name.contains("Amber spark"):continue
    var id:=m.get_instance_id()
    live_sources[id]=true
    # Create one owned variant for each currently active imported lens during
    # initial player setup (arc), then change just its color. No duplicate,
    # material replacement or shader-feature mutation between non-arc powers.
    var lens:BaseMaterial3D=_module_lens_cache.get(id)
    if lens==null:
     lens=m.duplicate() as BaseMaterial3D
     lens.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;lens.emission_enabled=false
     _module_lens_cache[id]=lens;module_lens_allocations+=1
    if equipped_module=="arc":
     if item.get_surface_override_material(surface)!=null:item.set_surface_override_material(surface,null)
     continue
    var color:Color=MODULE_COLORS[equipped_module]
    if lens.albedo_color!=color:lens.albedo_color=color
    if item.get_surface_override_material(surface)!=lens:item.set_surface_override_material(surface,lens)
 # Profile replacement may point to a different immutable source. Retire old
 # variants so repeated quality changes cannot grow the player-owned cache.
 for id in _module_lens_cache.keys():
  if not live_sources.has(id):_module_lens_cache.erase(id)


func begin_flight()->bool:
 if not active or not flight_allowed or not is_on_floor() or flight_cooldown>0.0 or not pay_energy(14.0):return false
 flight_origin_y=global_position.y
 flight_left=.72+.16*mini(5,flight_tier-1)
 return true

func stop_flight()->void:
 if flight_left>0:
  flight_left=0.0;flight_cooldown=2.2

var foldframe:RefCounted
var fold_pose:RefCounted
var fold_wrist:RefCounted
var foldframe_unlocked:=false
var shield_left:=0.0
var invincible_left:=0.0
var post_hit_grace:=.30
var yaw:=0.0
var pitch:=-0.10
var camera:Camera3D
var camera_pivot:Node3D
var spring:SpringArm3D
var avatar:Node3D
var hero_actor:Node3D
var first_person_gear:Node3D
var lamp:SpotLight3D
const SUPPORT_PATH:="res://assets/characters/hero_support_hand.glb"
const SUPPORT_MOBILE:="res://assets/characters/hero_support_hand_mobile.glb"
const SLEEVE_PATH:="res://assets/characters/hero_sleeve_extension.glb"
const VIEWMODEL_SCALE:=.66
var gear_base:=Vector3(.095,-.31,-.24)
var support_base:=Vector3(-.095,-.32,-.25)
var support_gear:Node3D
var support_animation:AnimationPlayer
var support_model:Node3D
var support_mobile:=false
var _avatar_world_yaw:=0.0
var viewmodel_fill:OmniLight3D
var _step_bob:=0.0
var gear_animation:AnimationPlayer
var gear_authored:=false
var gear_model:Node3D
var gear_mobile:=false
var animation:AnimationPlayer
var attack_motion:=0.0
var _view_action:="Idle"
var _view_action_time:=0.0
var _support_reveal:=0.0
var _support_hold_left:=0.0
var _viewmodel_lower:=0.0
const SUPPORT_RAISE_SECONDS:=.18
const SUPPORT_STOW_SECONDS:=.26
var impulse:=Vector3.ZERO
var _moving:=false
var footsteps:=0.0
var _step_travel:=0.0

func _ready()->void:
 collision_layer=2
 collision_mask=1|4
 floor_snap_length=0.35
 floor_max_angle=deg_to_rad(50)
 safe_margin=0.025
 var collider:=CollisionShape3D.new()
 var capsule:=CapsuleShape3D.new()
 capsule.radius=0.38; capsule.height=1.75
 collider.position.y=0.875; collider.shape=capsule; add_child(collider)
 if foldframe_unlocked:
  foldframe=Foldframe.new();foldframe.bind(self,collider)
 avatar=Node3D.new(); avatar.name="Avatar"; add_child(avatar)
 var actor_path:=Budget.actor_path("hero",str(get_meta("graphics_preset","balanced"))=="performance")
 if ResourceLoader.exists(actor_path):
  var scene:Variant=load(actor_path)
  if scene is PackedScene:
   var body:Node=scene.instantiate(); avatar.add_child(body)
   if body is Node3D:hero_actor=body;Budget.mark_actor(hero_actor,"hero",actor_path)
   animation=_find_animation(body)
   if animation:
    if cast_pose.bind(hero_actor):animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    for clip:String in animation.get_animation_list():
     var lower:=clip.to_lower()
     if lower.ends_with("walk") or lower.ends_with("idle") or lower.ends_with("run"):animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 else:
  # QA-only visible geometry, rejected by final asset gate.
  var fallback:=MeshInstance3D.new(); var mesh:=CapsuleMesh.new(); mesh.height=1.8;mesh.radius=0.36
  fallback.mesh=mesh;fallback.position.y=0.9;avatar.add_child(fallback)
 camera_pivot=Node3D.new(); camera_pivot.name="CameraPivot"; camera_pivot.position=Vector3(0,1.53,0);add_child(camera_pivot)
 spring=SpringArm3D.new();spring.name="CollisionArm";spring.collision_mask=1; spring.spring_length=4.3;spring.margin=0.15
 var shape:=SphereShape3D.new();shape.radius=0.17;spring.shape=shape;camera_pivot.add_child(spring)
 spring.add_excluded_object(get_rid())
 camera=Camera3D.new(); camera.fov=72;camera.near=0.08;camera.far=160;camera.current=true;spring.add_child(camera)
 lamp=SpotLight3D.new();lamp.name="WristSignalLamp";lamp.light_color=Color("#a6e1ee");lamp.light_energy=7.5;lamp.spot_range=23.0;lamp.spot_angle=36;lamp.spot_attenuation=.48;lamp.spot_angle_attenuation=.75;lamp.shadow_enabled=false;camera.add_child(lamp);lamp.position=Vector3(0.22,0.06,0);lamp.visible=false
 first_person_gear=Node3D.new(); first_person_gear.name="SparkGauntlet";camera.add_child(first_person_gear); first_person_gear.position=gear_base
 var gear_path:=GEAR_MOBILE if str(get_meta("graphics_preset","balanced"))=="performance" and ResourceLoader.exists(GEAR_MOBILE,"PackedScene") else GEAR_FULL
 if ResourceLoader.exists(gear_path,"PackedScene"):
  var pack:=load(gear_path) as PackedScene
  if pack:
   var arm:=pack.instantiate()
   if arm is Node3D:
    first_person_gear.add_child(arm);gear_model=arm;gear_mobile=gear_path==GEAR_MOBILE;gear_animation=_find_animation(arm);gear_authored=true
    first_person_gear.rotation=Vector3(.17,-.08,-.06)
    if gear_animation:
     for clip in gear_animation.get_animation_list():
      if str(clip).to_lower().ends_with("idle"):gear_animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
     gear_animation.animation_finished.connect(func(_clip:StringName):_play_gear("Idle"))
     _play_gear("Idle")
   else:arm.free()
 if not gear_authored:
  # Isolated QA fallback; not an accepted production asset.
  gear_base=Vector3(0.43,-0.33,-0.72);first_person_gear.position=gear_base;_make_gear()
 if ResourceLoader.exists(SLEEVE_PATH,"PackedScene"):
  first_person_gear.add_child((load(SLEEVE_PATH) as PackedScene).instantiate())
 support_gear=Node3D.new();support_gear.name="SupportArm";camera.add_child(support_gear)
 support_gear.position=support_base+Vector3(0,-.56,.08);support_gear.hide();support_gear.rotation=Vector3(.23,.08,.055)
 var support_path:=SUPPORT_MOBILE if str(get_meta("graphics_preset","balanced"))=="performance" and ResourceLoader.exists(SUPPORT_MOBILE,"PackedScene") else SUPPORT_PATH
 if ResourceLoader.exists(support_path,"PackedScene"):
  support_model=(load(support_path) as PackedScene).instantiate() as Node3D
  support_mobile=support_path==SUPPORT_MOBILE
  support_gear.add_child(support_model);support_animation=_find_animation(support_model)
  if support_animation:
   for clip in support_animation.get_animation_list():
    if str(clip).to_lower().ends_with("idle"):support_animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
   support_animation.animation_finished.connect(func(_clip:StringName):_play_support("Idle"))
   _play_support("Idle")
 Budget.apply_actor(support_gear,str(get_meta("graphics_preset","balanced"))=="performance")
 # A low-energy neutral bounce lights only the viewmodel mesh layer; this
 # prevents blacked-out finger articulation without bleaching the world.
 for holder in [first_person_gear,support_gear]:
  for part:MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
   part.layers=2
 viewmodel_fill=OmniLight3D.new();viewmodel_fill.name="ViewmodelBounce";camera.add_child(viewmodel_fill)
 viewmodel_fill.position=Vector3(0,.22,-.42);viewmodel_fill.light_color=Color("#d7e1e9")
 viewmodel_fill.omni_range=1.6;viewmodel_fill.omni_attenuation=1.7;viewmodel_fill.light_energy=.56
 viewmodel_fill.light_cull_mask=2;viewmodel_fill.shadow_enabled=false
 _avatar_world_yaw=rotation.y
 set_perspective(camera_mode)
 if foldframe!=null and is_instance_valid(hero_actor) and is_instance_valid(animation):
  fold_pose=FoldPose.new();fold_pose.bind(hero_actor,animation,str(get_meta("graphics_preset","balanced"))=="performance")
  fold_wrist=FoldWrist.new();fold_wrist.bind(first_person_gear,str(get_meta("graphics_preset","balanced"))=="performance")

## Switch immutable mesh resources while retaining the live articulated nodes,
## current animation, clip timing, camera transform and input state.
## Quality and Balanced always restore the original textured geometry.
func set_avatar_render_profile(low:bool)->bool:
 if not is_instance_valid(hero_actor):return false
 var ok:=Budget.set_actor_profile(hero_actor,low)
 if fold_pose!=null:ok=fold_pose.set_mobile(low) and ok
 return ok

func set_gear_render_profile(low:bool)->bool:
 if not _set_support_profile(low):return false
 if is_instance_valid(support_gear):Budget.apply_actor(support_gear,low)
 if fold_wrist!=null and not fold_wrist.set_mobile(low):return false
 if not gear_authored or not is_instance_valid(gear_model):return false
 if gear_mobile==low:return true
 var path:=GEAR_MOBILE if low else GEAR_FULL
 var pack:=load(path) as PackedScene if ResourceLoader.exists(path,"PackedScene") else null
 if pack==null:return false
 var source:=pack.instantiate() as Node3D
 if source==null:return false
 var swaps:Array[Dictionary]=[]
 for n in gear_model.find_children("*","MeshInstance3D",true,false):
  var relative:=gear_model.get_path_to(n)
  var reference:=source.get_node_or_null(relative) as MeshInstance3D
  if reference==null or reference.mesh==null:
   source.free();push_warning("Gauntlet profile mesh mismatch: "+str(relative));return false
  var old_box:AABB=n.mesh.get_aabb()
  var new_box:=reference.mesh.get_aabb()
  if old_box.position.distance_to(new_box.position)>.0001 or old_box.size.distance_to(new_box.size)>.0001:
   source.free();push_warning("Gauntlet atlas bounds mismatch: "+str(relative));return false
  swaps.append({"node":n,"mesh":reference.mesh})
 if swaps.size()!=11:
  source.free();push_warning("Gauntlet atlas expected 11 rigid nodes");return false
 for entry in swaps:
  var part:MeshInstance3D=entry.node
  for index in part.mesh.get_surface_count():part.set_surface_override_material(index,null)
  for key in part.get_meta_list():
   if str(key).begins_with("budget_original_") or str(key).begins_with("budget_fast_"):part.remove_meta(key)
  part.mesh=entry.mesh
 source.free()
 gear_mobile=low
 return true

# Switch only support meshes: keep every joint and active animation intact.
func _set_support_profile(low:bool)->bool:
 if not is_instance_valid(support_model):return true
 if support_mobile==low:return true
 var path:=SUPPORT_MOBILE if low else SUPPORT_PATH
 if not ResourceLoader.exists(path,"PackedScene"):return false
 var src:Node3D=(load(path) as PackedScene).instantiate() as Node3D
 if src==null:return false
 var swaps:Array[Dictionary]=[]
 for n:MeshInstance3D in support_model.find_children("*","MeshInstance3D",true,false):
  var reference:=src.get_node_or_null(support_model.get_path_to(n)) as MeshInstance3D
  if reference==null or reference.mesh==null:
   src.free();return false
  var a:=n.mesh.get_aabb();var b:=reference.mesh.get_aabb()
  if a.position.distance_to(b.position)>.0001 or a.size.distance_to(b.size)>.0001:
   src.free();return false
  swaps.append({"node":n,"mesh":reference.mesh})
 if swaps.size()!=12:
  src.free();return false
 for entry in swaps:
  var part:MeshInstance3D=entry.node
  for index in part.mesh.get_surface_count():part.set_surface_override_material(index,null)
  for key in part.get_meta_list():
   if str(key).begins_with("budget_original_") or str(key).begins_with("budget_fast_"):part.remove_meta(key)
  part.mesh=entry.mesh
 src.free()
 support_mobile=low
 return true

func _find_animation(n:Node)->AnimationPlayer:
 if n is AnimationPlayer: return n
 for c in n.get_children():
  var found:=_find_animation(c)
  if found: return found
 return null

func _gear_mesh(mesh:Mesh,pos:Vector3,scale_:Vector3,color:Color,metal:float=0.4,emission:Color=Color.BLACK)->MeshInstance3D:
 var item:=MeshInstance3D.new();item.mesh=mesh;item.position=pos;item.scale=scale_
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=0.5
 if emission!=Color.BLACK: m.emission_enabled=true;m.emission=emission;m.emission_energy_multiplier=1.7
 item.material_override=m;first_person_gear.add_child(item);return item

func _make_gear()->void:
 var base:=CylinderMesh.new();base.top_radius=0.16;base.bottom_radius=0.12;base.height=0.62;base.radial_segments=12
 var a:=_gear_mesh(base,Vector3(0,-0.045,0.04),Vector3.ONE,Color("#27363f"),0.84);a.rotation.x=PI/2
 var plate:=BoxMesh.new();plate.size=Vector3(0.30,0.13,0.29)
 var p:=_gear_mesh(plate,Vector3(0,0.07,-0.02),Vector3.ONE,Color("#b17c52"));p.rotation.z=0.07
 var lens:=SphereMesh.new();lens.radius=0.15;lens.height=0.3;lens.radial_segments=16;lens.rings=8
 _gear_mesh(lens,Vector3(0,0,-0.31),Vector3(0.78,0.8,0.4),Color("#f6b75f"),0.2,Color("#d57d24"))
 for i in range(3):
  var ring:=TorusMesh.new();ring.inner_radius=0.12;ring.outer_radius=0.16;ring.rings=12;ring.ring_segments=8
  var v:=_gear_mesh(ring,Vector3(0,-0.02,-0.22+0.14*i),Vector3.ONE,Color("#476773"),0.6);v.rotation.x=PI/2
 for i in [-1,1]:
  var strip:=BoxMesh.new();strip.size=Vector3(0.026,0.03,0.24)
  _gear_mesh(strip,Vector3(0.09*i,0.115,0.015),Vector3.ONE,Color("#f0cc85"),0.0,Color("#e7a33e"))

func set_perspective(mode:String)->void:
 var desired:="fpp" if mode=="fpp" else "tpp"
 var target:=0.0 if desired=="fpp" else 1.0
 if desired==camera_mode and is_equal_approx(camera_target,target) and camera_transition<1.0:return
 camera_mode=desired
 camera_from=camera_blend
 camera_target=target
 if camera==null:return
 if active and absf(camera_from-camera_target)>0.001:
  camera_transition=0.0
 else:
  camera_transition=1.0
  camera_blend=camera_target
  _camera_geometry()
 perspective_changed.emit(camera_mode)

func _camera_geometry()->void:
 if camera==null:return
 spring.spring_length=3.65*camera_blend
 var stance:float=float(foldframe.visual_mix) if foldframe!=null else 0.0
 camera_pivot.position=Vector3(0,lerpf(1.62,.87,stance),0).lerp(Vector3(lerpf(.38,.18,stance),lerpf(1.72,.94,stance),0),camera_blend)
 camera.fov=lerpf(78.0,68.0,camera_blend)
 _camera_model_visibility()
 camera.position.y=lerpf(.045,0.0,smoothstep(0.0,.30,camera_blend))

# A compressed shoulder camera needs a coherent first-person fallback rather
# than seeing through the head or losing both arms. Physical camera stays swept.
func _camera_model_visibility()->void:
 var actual_distance:=spring.get_hit_length()
 # One representation owns the frame at all times. Gate the body on
 # physically cleared spring-arm distance; a small hysteresis prevents
 # alternating visibility at the near-wall clearance boundary.
 var clear_distance:=.84 if avatar.visible else .94
 var hero_clear:=actual_distance>clear_distance or (not active and camera_blend>.99)
 var hero_visible:=camera_blend>.30 and hero_clear
 var close_view:=active and camera_blend>.30 and not hero_clear
 var gear_visible:=not hero_visible
 # Lower the actual viewmodel rather than shrinking it into a floating
 # miniature hand during the camera pullback. In a fully compressed TPP
 # position, smoothly restore the primary-hand framing.
 var lower:=.16*smoothstep(.04,.30,camera_blend)
 if close_view:lower*=1.0-smoothstep(.30,.75,camera_blend)
 _viewmodel_lower=lower
 var gear_scale:=Vector3.ONE*VIEWMODEL_SCALE
 if avatar.visible!=hero_visible:avatar.visible=hero_visible
 if first_person_gear.visible!=gear_visible:first_person_gear.visible=gear_visible
 if first_person_gear.scale!=gear_scale:first_person_gear.scale=gear_scale
 if is_instance_valid(viewmodel_fill) and viewmodel_fill.visible!=gear_visible:viewmodel_fill.visible=gear_visible
 if is_instance_valid(support_gear):
  # Secondary tool arm stays holstered during ordinary locomotion and strike.
  # Hide only after completing its continuous below-screen stow.
  var support_visible:=gear_visible and _support_reveal>.0001
  if support_gear.visible!=support_visible:support_gear.visible=support_visible
  if support_animation and support_animation.active!=support_visible:support_animation.active=support_visible
  if support_gear.scale!=gear_scale:support_gear.scale=gear_scale

func _update_camera(dt:float)->void:
 if camera_transition<1.0:
  camera_transition=minf(1.0,camera_transition+dt/CAMERA_TRANSITION_SECONDS)
  var ease:=smoothstep(0.0,1.0,camera_transition)
  camera_blend=lerpf(camera_from,camera_target,ease)
 _camera_geometry()

func look(delta:Vector2)->void:
 if not active or input_lock:return
 yaw=wrapf(yaw-delta.x*0.003*look_multiplier,-PI,PI)
 pitch=clampf(pitch-delta.y*0.003*look_multiplier,-1.1,0.85)
 rotation.y=yaw; camera_pivot.rotation.x=pitch

func restore_stats(armor_level:int,fill:bool=true,battery_level:int=0)->void:
 max_health=100.0+20*armor_level
 max_energy=100.0+15.0*battery_level;energy_recovery=11.0+1.2*battery_level
 if fill: health=max_health;energy=max_energy
 else: health=minf(health,max_health);energy=minf(energy,max_energy)

func pay_energy(cost:float)->bool:
 if energy+0.001<cost:return false
 energy=clampf(energy-cost,0.0,max_energy);return true

func give_shield(duration:float)->void:
 shield_left=maxf(shield_left,duration)

func take_damage(amount:float,source:Vector3)->void:
 if not active or health<=0 or invincible_left>0:return
 var actual:=maxf(amount,0.0)
 if shield_left>0: actual*=0.2
 if actual<=0:return
 health=maxf(health-actual,0.0);invincible_left=post_hit_grace
 if foldframe!=null:foldframe.cancel()
 hurt.emit(actual)
 if source.is_finite() and Vector2(source.x-global_position.x,source.z-global_position.z).length_squared()>.01:
  hurt_direction.emit(source,shield_left>0.0)
 var push:=global_position-source;push.y=0
 if push.length_squared()>0.01:impulse+=push.normalized()*1.3
 if health<=0:
  active=false;downed.emit()

func _play_gear(wanted:String)->void:
 if not gear_animation:return
 for clip in gear_animation.get_animation_list():
  if str(clip).to_lower().ends_with(wanted.to_lower()):
   if gear_animation.current_animation!=clip or not gear_animation.is_playing():gear_animation.play(clip,0.03)
   return

func _play_support(wanted:String)->void:
 if not support_animation:return
 for clip in support_animation.get_animation_list():
  if str(clip).to_lower().ends_with(wanted.to_lower()):
   if support_animation.current_animation!=clip or not support_animation.is_playing():support_animation.play(clip,.035)
   return

func animate_attack(kind:String="arc")->void:
 attack_motion=0.18
 if animation:animation.speed_scale=1.0
 if cast_pose.valid():cast_pose.begin(kind,pitch)
 elif animation:_play_clip(["Attack","attack","Hit"])
 if camera_mode=="fpp" or first_person_gear.visible:
  var pose:String={"arc":"Strike","plasma":"Pulse","magnet":"Magnet","pulse":"Pulse","shield":"Shield","slow":"Magnet","meteor":"Pulse","thread":"Magnet","forge":"Pulse","prism":"Magnet","inertia":"Shield"}.get(kind,"Strike")
  _view_action=pose;_view_action_time=0.0
  _play_gear(pose)
  if pose!="Strike":
   _support_hold_left=clampf({"Magnet":1.05,"Pulse":.85,"Shield":.85}.get(pose,.80),.55,1.20)
   _play_support(pose)
  else:
   # Ordinary strike keeps the secondary arm out of the aiming view.
   _support_hold_left=0.0


func cast_visual_origin()->Vector3:
 if is_instance_valid(avatar) and avatar.visible:
  var wrist:=cast_pose.palm(true)
  if is_instance_valid(wrist):return wrist.to_global(Vector3(0,-.06,0))
 if is_instance_valid(first_person_gear) and first_person_gear.visible:
  return first_person_gear.to_global(Vector3(0,.025,-.54))
 return global_position+Vector3.UP*1.28+global_basis.x*.36

func _play_clip(names:Array)->bool:
 if not animation:return false
 for wanted:String in names:
  for name_:String in animation.get_animation_list():
   if name_.to_lower().ends_with(wanted.to_lower()):
    if animation.current_animation!=name_ or not animation.is_playing(): animation.play(name_,0.15)
    return true
 return false

func _physics_process(dt:float)->void:
 if not active:
  stop_flight()
  if foldframe!=null:foldframe.tick(dt,false,is_on_floor())
  velocity=Vector3.ZERO;_step_travel=0.0;return
 if foldframe!=null:foldframe.tick(dt,not input_lock and health>0,is_on_floor())
 var previous_switch:=module_switch_left
 module_switch_left=maxf(0.0,module_switch_left-dt)
 if previous_switch>MODULE_SWITCH_SECONDS*.5 and module_switch_left<=MODULE_SWITCH_SECONDS*.5:
  equipped_module=pending_module;apply_module_lens()
 flight_cooldown=maxf(0.0,flight_cooldown-dt)
 _support_hold_left=maxf(0.0,_support_hold_left-dt)
 var support_target:=1.0 if _support_hold_left>0.0 else 0.0
 _support_reveal=move_toward(_support_reveal,support_target,dt/(SUPPORT_RAISE_SECONDS if support_target>_support_reveal else SUPPORT_STOW_SECONDS))
 _update_camera(dt)
 energy=minf(max_energy,energy+energy_recovery*dt)
 shield_left=maxf(0.0,shield_left-dt); invincible_left=maxf(0.0,invincible_left-dt)
 var input:=Vector2.ZERO
 if not input_lock:
  input=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))+touch_move
 input=input.limit_length(1.0)
 var sprint:bool=Input.is_physical_key_pressed(KEY_SHIFT) or touch_sprint
 if foldframe!=null and (foldframe.compact() or foldframe.transitioning()):sprint=false
 var stance_speed:float=float(foldframe.speed_factor()) if foldframe!=null else 1.0
 # Project the actual camera heading onto the walk plane. Pitch and camera
 # boom distance cannot alter speed, strafing or navigation direction.
 var forward:Vector3=-camera.global_basis.z
 forward.y=0.0
 forward=forward.normalized()
 var right:=forward.cross(Vector3.UP)
 var target:Vector3=(right*input.x-forward*input.y)*(RUN if sprint else WALK)*stance_speed
 var rate:float=20.0 if input.length()>0.02 else 28.0
 velocity.x=move_toward(velocity.x,target.x,dt*rate);velocity.z=move_toward(velocity.z,target.z,dt*rate)
 velocity.y=0.0 if is_on_floor() else maxf(-25.0,velocity.y-22.0*dt)
 if flight_left>0:
  var probe:=global_position+Vector3(velocity.x,0,velocity.z)*.22
  var floor_hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*.20,Vector3(probe.x,flight_origin_y-.45,probe.z),1,[get_rid()]))
  if floor_hit.is_empty() or absf(float(floor_hit.position.y)-flight_origin_y)>.45:
   velocity.x=0.0;velocity.z=0.0;stop_flight()
  else:
   var max_lift:=.72+.10*mini(5,flight_tier-1)
   velocity.y=clampf((flight_origin_y+max_lift-global_position.y)*8.0,-2.0,2.25)
   flight_left=maxf(0.0,flight_left-dt)
   if flight_left<=0:flight_cooldown=2.2
 if impulse.length_squared()>0.01:
  velocity.x+=impulse.x;velocity.z+=impulse.z;impulse=impulse.move_toward(Vector3.ZERO,dt*15)
 var pre_move:=global_position
 move_and_slide()
 var moving:=input.length()>0.1
 # Footsteps are tied to measured grounded displacement, not key state alone.
 # Running in place against a collider or rotating the camera is silent.
 var displacement:=global_position-pre_move
 displacement.y=0.0
 var travel:=displacement.length()
 var horizontal_speed:=travel/maxf(dt,.0001)
 var locomoting:=moving and is_on_floor() and horizontal_speed>.15
 # The camera/root keeps its aim yaw; the visible third-person character
 # follows displacement without rotating aim or the collider.
 if camera_blend>.20:
  var desired_heading:=_avatar_world_yaw
  if attack_motion>0 or cast_pose.active():desired_heading=rotation.y
  elif locomoting:desired_heading=atan2(-displacement.x,-displacement.z)
  _avatar_world_yaw=lerp_angle(_avatar_world_yaw,desired_heading,1.0-exp(-14.0*dt))
 else:_avatar_world_yaw=rotation.y
 avatar.rotation.y=wrapf(_avatar_world_yaw-rotation.y,-PI,PI)
 if moving and is_on_floor() and travel>0.0001 and travel<maxf(.30,RUN*dt*1.8):
  _step_travel+=travel
  var spacing:=2.5 if sprint else 1.95
  if _step_travel>=spacing:
   _step_travel=fmod(_step_travel,spacing)
   footfall.emit(sprint)
 elif not moving or not is_on_floor():_step_travel=0.0
 cast_pose.restore_base()
 var folding_visual:=false
 if fold_pose!=null:folding_visual=fold_pose.apply(foldframe.visual_mix,dt,locomoting)
 if fold_wrist!=null:fold_wrist.apply(foldframe.visual_mix)
 if attack_motion>0:attack_motion=maxf(0.0,attack_motion-dt)
 # The articulated cast layer no longer interrupts the feet or root motion.
 # Normal locomotion stays active throughout a cast; fallback keeps old clip.
 if cast_pose.valid() or attack_motion<=0.0:
  if locomoting and not folding_visual:
   if animation:animation.speed_scale=clampf(horizontal_speed/(.94/.50/.48),.15,2.3)
   _play_clip(["StrideRun","Run","Walk","Idle"])
  elif not folding_visual:
   if animation:animation.speed_scale=1.0
   _play_clip(["Idle"])
 if cast_pose.valid():
  if folding_visual:cast_pose.clear()
  else:
   if animation and animation.active:animation.advance(dt)
   cast_pose.tick(dt,pitch,pending_module if module_switch_left>0.0 else equipped_module,locomoting,sprint,not input_lock and flight_left<=0.0,wrapf(rotation.y-_avatar_world_yaw,-PI,PI))
 _view_action_time+=dt
 if first_person_gear.visible:
  # Separate visual-only staging from combat/aim and original finger
  # articulation. Strike leads with primary arm; tool interaction leads
  # with left support. The approach/return remains continuous.
  var q:=sin(PI*clampf(_view_action_time/.46,0.0,1.0))
  var right_pose:=Vector3.ZERO;var left_pose:=Vector3.ZERO
  var right_rot:=Vector3.ZERO;var left_rot:=Vector3.ZERO
  if _view_action=="Strike":
   right_pose=Vector3(0,.035,-.10)*q;right_rot=Vector3(.07,0,-.08)*q
   left_pose=Vector3(0,-.02,.035)*q
  elif _view_action=="Magnet":
   left_pose=Vector3(0,.045,-.09)*q;left_rot=Vector3(.15,-.05,.13)*q
   right_pose=Vector3(0,-.015,.024)*q
  elif _view_action=="Pulse" or _view_action=="Shield":
   left_pose=Vector3(0,.035,-.05)*q;right_pose=Vector3(0,.025,-.05)*q
   left_rot=Vector3(.08,-.03,.10)*q;right_rot=Vector3(.08,.03,-.10)*q
  if locomoting:footsteps+=travel*1.65
  _step_bob=lerpf(_step_bob,clampf(horizontal_speed/WALK,0.0,1.0) if locomoting else 0.0,1.0-exp(-14.0*dt))
  var retract:=0.0
  var from:Vector3=camera.global_position
  # A central ray plus both arm paths catches oblique nearby walls.
  for endpoint in [Vector3(0,0,-.85),Vector3(.23,-.16,-.82),Vector3(-.23,-.16,-.82)]:
   var to:Vector3=camera.to_global(endpoint)
   var query:=PhysicsRayQueryParameters3D.create(from,to,1,[get_rid()])
   var hit:=get_world_3d().direct_space_state.intersect_ray(query)
   if not hit.is_empty():retract=maxf(retract,clampf(from.distance_to(to)-from.distance_to(hit.position),0.0,.22))
  var bob:=0.0 if reduced_motion else _step_bob
  first_person_gear.position=gear_base+Vector3(sin(footsteps)*.013*bob,-_viewmodel_lower-retract*.65+absf(cos(footsteps))*.010*bob,attack_motion*.18+retract)+right_pose*(1.0-retract/.22)
  var turn:=(.55 if reduced_motion else TAU)*smoothstep(0.0,1.0,1.0-module_switch_left/MODULE_SWITCH_SECONDS) if module_switch_left>0.0 else 0.0
  if reduced_motion:turn=sin(turn/.55*PI)*.30
  first_person_gear.rotation=Vector3((.17 if gear_authored else 0.0)-attack_motion*.65,-.08 if gear_authored else 0.0,-.06+turn)+right_rot
  if is_instance_valid(support_gear):
   var raised:=smoothstep(0.0,1.0,_support_reveal)
   support_gear.position=support_base+Vector3(-sin(footsteps)*.011*bob,-_viewmodel_lower-retract*.66+absf(sin(footsteps))*.012*bob,attack_motion*.11+retract)+left_pose*(1.0-retract/.22)+Vector3(0,-.56,.08)*(1.0-raised)
   support_gear.rotation=Vector3(.23-attack_motion*.35,.08,.055)+left_rot+Vector3(-.16,0,0)*(1.0-raised)
 _moving=locomoting

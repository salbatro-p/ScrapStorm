extends CharacterBody3D
signal hurt(amount:float)
signal hurt_direction(source:Vector3, shielded:bool)
signal downed
signal perspective_changed(mode:String)
signal footfall(sprinting:bool)
const FoldWrist=preload("res://gameplay/foldframe_wrist.gd")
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
var gear_base:=Vector3(0.40,-0.33,-0.42)
var gear_animation:AnimationPlayer
var gear_authored:=false
var gear_model:Node3D
var gear_mobile:=false
var animation:AnimationPlayer
var attack_motion:=0.0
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
 lamp=SpotLight3D.new();lamp.name="WristSignalLamp";lamp.light_color=Color("#a6e1ee");lamp.light_energy=1.9;lamp.spot_range=14.0;lamp.spot_angle=22;lamp.spot_angle_attenuation=1.6;lamp.shadow_enabled=false;camera.add_child(lamp);lamp.position=Vector3(0.22,0.06,0);lamp.visible=false
 first_person_gear=Node3D.new(); first_person_gear.name="SparkGauntlet";camera.add_child(first_person_gear); first_person_gear.position=gear_base
 var gear_path:=GEAR_MOBILE if str(get_meta("graphics_preset","balanced"))=="performance" and ResourceLoader.exists(GEAR_MOBILE,"PackedScene") else GEAR_FULL
 if ResourceLoader.exists(gear_path,"PackedScene"):
  var pack:=load(gear_path) as PackedScene
  if pack:
   var arm:=pack.instantiate()
   if arm is Node3D:
    first_person_gear.add_child(arm);gear_model=arm;gear_mobile=gear_path==GEAR_MOBILE;gear_animation=_find_animation(arm);gear_authored=true
    first_person_gear.rotation=Vector3(0.12,0.27,-0.06)
    if gear_animation:
     for clip in gear_animation.get_animation_list():
      if str(clip).to_lower().ends_with("idle"):gear_animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
     gear_animation.animation_finished.connect(func(_clip:StringName):_play_gear("Idle"))
     _play_gear("Idle")
   else:arm.free()
 if not gear_authored:
  # Isolated QA fallback; not an accepted production asset.
  gear_base=Vector3(0.43,-0.33,-0.72);first_person_gear.position=gear_base;_make_gear()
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
 # The physical spring arm may compress against scenery. Avoid rendering the
 # hero from inside its mesh even if the requested perspective is third person.
 var actual_distance:=spring.get_hit_length()
 var hero_clear:=actual_distance>0.82 or (not active and camera_blend>0.99)
 avatar.visible=camera_blend>0.32 and hero_clear
 first_person_gear.visible=camera_blend<0.25
 first_person_gear.scale=Vector3.ONE*clampf(1.0-smoothstep(0.0,0.25,camera_blend),0.05,1.0)
 if camera_blend<0.001:camera.position.y=0.045
 else:camera.position.y=0.0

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

func animate_attack(kind:String="arc")->void:
 attack_motion=0.18
 if animation: _play_clip(["Attack","attack","Hit"])
 if camera_mode=="fpp":_play_gear({"arc":"Strike","magnet":"Magnet","pulse":"Pulse","shield":"Shield","slow":"Magnet","meteor":"Pulse","thread":"Magnet","forge":"Pulse","prism":"Magnet","inertia":"Shield"}.get(kind,"Strike"))

func _play_clip(names:Array)->bool:
 if not animation:return false
 for name_:String in animation.get_animation_list():
  for wanted:String in names:
   if name_.to_lower().ends_with(wanted.to_lower()):
    if animation.current_animation!=name_: animation.play(name_,0.15)
    return true
 return false

func _physics_process(dt:float)->void:
 if not active:
  if foldframe!=null:foldframe.tick(dt,false,is_on_floor())
  velocity=Vector3.ZERO;_step_travel=0.0;return
 if foldframe!=null:foldframe.tick(dt,not input_lock and health>0,is_on_floor())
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
 var target:=global_transform.basis*Vector3(input.x,0,input.y)*(RUN if sprint else WALK)*stance_speed
 var rate:float=20.0 if input.length()>0.02 else 28.0
 velocity.x=move_toward(velocity.x,target.x,dt*rate);velocity.z=move_toward(velocity.z,target.z,dt*rate)
 velocity.y=0.0 if is_on_floor() else maxf(-25.0,velocity.y-22.0*dt)
 if impulse.length_squared()>0.01:
  velocity.x+=impulse.x;velocity.z+=impulse.z;impulse=impulse.move_toward(Vector3.ZERO,dt*15)
 var pre_move:=global_position
 move_and_slide()
 var moving:=input.length()>0.1
 # Footsteps are tied to measured grounded displacement, not key state alone.
 # Running in place against a collider or rotating the camera is silent.
 var travel:=Vector2(global_position.x-pre_move.x,global_position.z-pre_move.z).length()
 if moving and is_on_floor() and travel>0.0001 and travel<maxf(.30,RUN*dt*1.8):
  _step_travel+=travel
  var spacing:=2.5 if sprint else 1.95
  if _step_travel>=spacing:
   _step_travel=fmod(_step_travel,spacing)
   footfall.emit(sprint)
 elif not moving or not is_on_floor():_step_travel=0.0
 var folding_visual:=false
 if fold_pose!=null:folding_visual=fold_pose.apply(foldframe.visual_mix,dt,moving and travel>.001)
 if fold_wrist!=null:fold_wrist.apply(foldframe.visual_mix)
 if attack_motion>0:
  attack_motion=maxf(0.0,attack_motion-dt)
 elif moving and not folding_visual:
  _play_clip(["Run" if sprint else "Walk","Walk","Idle"])
 elif not folding_visual:
  _play_clip(["Idle"])
 if first_person_gear.visible:
  footsteps+=dt*8.0*input.length()
  var retract:=0.0
  var from:Vector3=camera.global_position;var direction:Vector3=-camera.global_basis.z
  var query:=PhysicsRayQueryParameters3D.create(from,from+direction*0.85,1,[get_rid()])
  var hit:=get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty():retract=clampf(0.85-from.distance_to(hit.position),0.0,0.38)
  var bob:=0.0 if reduced_motion else 1.0
  first_person_gear.position=gear_base+Vector3(sin(footsteps)*0.012*bob,-retract*0.38+absf(cos(footsteps))*0.010*bob,attack_motion*0.25+retract)
  first_person_gear.rotation.x=(0.12 if gear_authored else 0.0)-attack_motion*0.65
  first_person_gear.rotation.y=0.27 if gear_authored else 0.0
 _moving=moving

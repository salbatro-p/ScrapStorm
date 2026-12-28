extends RefCounted
## Foldframe production stance controller. Input requests are consumed only in physics.
## The real body transform is never assigned. A stance changes only when
## grounded and a fresh physics query confirms the complete target capsule.
signal transition_started(compact_target:bool)
signal transition_committed(compact:bool)
signal transition_rejected(reason:String)
const NORMAL_HEIGHT:=1.75
const NORMAL_RADIUS:=.38
const COMPACT_HEIGHT:=1.08
const COMPACT_RADIUS:=.38
const TRANSITION:=.28
const COST:=12.0
var charge_cost:=COST
const CLEARANCE:=.035
var body:CharacterBody3D
var collider:CollisionShape3D
var state:="normal"
var requested:=false
var remaining:=0.0
var visual_mix:=0.0
var normal_probe:=CapsuleShape3D.new()
var compact_probe:=CapsuleShape3D.new()

func bind(actor:CharacterBody3D,shape_node:CollisionShape3D)->bool:
 if not is_instance_valid(actor) or not is_instance_valid(shape_node) or not shape_node.shape is CapsuleShape3D or not actor.has_method("pay_energy"):return false
 body=actor;collider=shape_node
 normal_probe.radius=NORMAL_RADIUS;normal_probe.height=NORMAL_HEIGHT
 compact_probe.radius=COMPACT_RADIUS;compact_probe.height=COMPACT_HEIGHT
 return true
func request()->void:
 # Do not execute physics-space queries from the UI/input callback.
 if state in ["folding","unfolding"]:return
 requested=true
func clear_for(compact:bool)->bool:
 if not is_instance_valid(body) or not body.is_inside_tree():return false
 var shape:=compact_probe if compact else normal_probe
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=shape;query.collision_mask=body.collision_mask;query.exclude=[body.get_rid()]
 query.collide_with_bodies=true;query.collide_with_areas=false
 # Raise the probe very slightly off established ground; the body's
 # bottom stays at the same world position at commit, with native snap.
 query.transform=Transform3D(Basis.IDENTITY,body.global_position+Vector3.UP*(shape.height*.5+CLEARANCE))
 return body.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func transitioning()->bool:
 return state in ["folding","unfolding"]
func compact()->bool:
 return state in ["compact","unfolding"]
func cancel()->void:
 requested=false
 if not transitioning():return
 state="compact" if state=="unfolding" else "normal"
 remaining=0.0
 transition_rejected.emit("cancelled")
func tick(dt:float,allowed:bool,grounded:bool)->void:
 if not is_instance_valid(body) or not is_instance_valid(collider):return
 if not allowed:
  if requested:requested=false
  if transitioning():cancel()
 else:
  if requested:
   requested=false
   var to_compact:=state=="normal"
   if not grounded:transition_rejected.emit("ground_required")
   elif to_compact and float(body.get("energy"))<charge_cost:transition_rejected.emit("charge_required")
   elif not clear_for(to_compact):transition_rejected.emit("clearance_blocked")
   else:
    state="folding" if to_compact else "unfolding";remaining=TRANSITION
    transition_started.emit(to_compact)
  if transitioning():
   if not grounded:cancel()
   else:
    remaining=maxf(0.0,remaining-dt)
    if remaining<=0:
     var to_compact:=state=="folding"
     # The scene may have changed after initial clearance. Recheck before
     # touching a shape or committing any energy cost.
     if not clear_for(to_compact):
      state="normal" if to_compact else "compact"
      transition_rejected.emit("clearance_blocked")
     elif to_compact and not bool(body.call("pay_energy",charge_cost)):
      state="normal";transition_rejected.emit("charge_required")
     else:
      # Construct a separate shape resource. Never mutate a shared object
      # as other actor or fixture instances could use it.
      var replacement:=CapsuleShape3D.new()
      replacement.radius=COMPACT_RADIUS if to_compact else NORMAL_RADIUS
      replacement.height=COMPACT_HEIGHT if to_compact else NORMAL_HEIGHT
      collider.shape=replacement
      collider.position.y=replacement.height*.5
      state="compact" if to_compact else "normal"
      transition_committed.emit(to_compact)
 # Camera only rises after the standing shape was actually accepted.
 var target:=1.0 if state in ["compact","unfolding","folding"] else 0.0
 visual_mix=move_toward(visual_mix,target,dt/TRANSITION)
func speed_factor()->float:
 return 0.0 if transitioning() else (.64 if compact() else 1.0)

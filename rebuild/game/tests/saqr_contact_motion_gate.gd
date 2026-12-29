extends SceneTree
const Player=preload("res://gameplay/player.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var slab:=BoxShape3D.new();slab.size=Vector3(300,.4,300);col.shape=slab;col.position.y=-.2;floor.add_child(col);stage.add_child(floor)
 var p:=Player.new();stage.add_child(p);p.active=true;p.set_perspective("tpp")
 for i in range(30):await physics_frame
 p.touch_move=Vector2(0,-1)
 for sprint in [false,true]:
  p.touch_sprint=sprint
  for i in range(45):await physics_frame
  var feet:Dictionary={}
  for side in ["L","R"]:feet[side]=p.hero_actor.find_child("Foot_"+side,true,false)
  check(p.animation.current_animation=="StrideRun","motion uses priority contact clip sprint="+str(sprint))
  check(absf(p.animation.current_animation_length-.48)<.001,"all inherited channels retimed")
  var prev:Dictionary={};var errors:Array[float]=[]
  var last_phase:=0.0
  for i in range(150):
   await physics_frame
   var phase:=p.animation.current_animation_position/p.animation.current_animation_length
   for side in ["L","R"]:
    var node:Node3D=feet[side]
    if node==null:continue
    var fphase:=fposmod(phase+(0.0 if side=="L" else .5),1.0)
    var oldphase:=fposmod(last_phase+(0.0 if side=="L" else .5),1.0)
    if fphase>.08 and fphase<.42 and oldphase>.08 and oldphase<.42 and prev.has(side):
     var current:Vector3=node.global_position;var delta:Vector3=current-prev[side]
     errors.append(Vector2(delta.x,delta.z).length())
    prev[side]=node.global_position
   last_phase=phase
  var mean:float=errors.reduce(func(a,b):return a+b,0.0)/errors.size() if not errors.is_empty() else 999.0
  var peak:float=errors.max() if not errors.is_empty() else 999.0
  print("SAQR_CONTACT ",JSON.stringify({"sprint":sprint,"samples":errors.size(),"mean_m_per_tick":mean,"peak_m_per_tick":peak,"speed_scale":p.animation.speed_scale}))
  check(errors.size()>45 and mean<.015 and peak<.035,"planted foot world slip bounded")
 stage.queue_free();await process_frame
 print("SAQR_CONTACT_GATE ",passed,"/",passed+failed)
 quit(1 if failed else 0)

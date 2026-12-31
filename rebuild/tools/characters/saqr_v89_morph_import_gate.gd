extends SceneTree
var checks=0
var fails=[]
func check(v:bool,label:String):
 checks+=1
 if not v:fails.append(label)
func _initialize():
 call_deferred("go")
func walk(n:Node,res:Dictionary):
 if n is MeshInstance3D and n.mesh and n.get_blend_shape_count()>0:
  res.mesh=n
 if n is AnimationPlayer:res.player=n
 for c in n.get_children():walk(c,res)
func go():
 var packed=load("res://assets/characters/hero.glb")
 check(packed!=null,"GLB loads")
 if packed==null:quit(1);return
 var actor=packed.instantiate();root.add_child(actor)
 await process_frame
 var res={}
 walk(actor,res)
 check(res.has("mesh"),"blend mesh present")
 check(res.has("player"),"animation player exists")
 if not res.has("mesh") or not res.has("player"):
  print("V89_MORPH_AUDIT ",JSON.stringify({"checks":checks,"fails":fails}))
  quit(1);return
 var m:MeshInstance3D=res.mesh
 var a:AnimationPlayer=res.player
 var n=m.get_blend_shape_count()
 check(n>=30,"actual imported morph targets")
 var clips=[]
 for key in a.get_animation_list():
  if key=="RESET":continue
  var anim=a.get_animation(key)
  var morph=0
  for i in anim.get_track_count():
   if anim.track_get_type(i)==Animation.TYPE_BLEND_SHAPE:morph+=1
  check(morph>=n,"one imported track per target "+str(key))
  var sm=[]
  a.play(key)
  for ratio in [0.0,0.14,0.33,0.56,0.81,0.97]:
   a.seek(anim.length*ratio,true)
   a.advance(0)
   var sum=0.0
   var active=0
   for j in n:
    var v=m.get_blend_shape_value(j)
    sum+=v
    if abs(v)>0.0001:active+=1
    check(v>=-0.001 and v<=1.001,"bounded "+str(key)+" "+str(ratio)+" "+str(j))
   check(abs(sum-1.0)<0.02,"normalized "+str(key)+" "+str(ratio))
   check(active<=2,"only adjacent pose shapes active "+str(key)+" "+str(ratio))
   sm.append({"fraction":ratio,"sum":sum,"active":active})
  clips.append({"clip":str(key),"length":anim.length,"morph_tracks":morph,"samples":sm})
 print("V89_MORPH_AUDIT ",JSON.stringify({"checks":checks,"fails":fails,"morph_targets":n,"clips":clips}))
 quit(0 if fails.is_empty() else 1)

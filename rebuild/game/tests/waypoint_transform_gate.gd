extends SceneTree
const Waypoint=preload("res://gameplay/waypoint.gd")
var failures:=0
var checks:=0
func check(ok:bool,message:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",message)
func _initialize()->void:call_deferred("run")
func run()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var camera:=Camera3D.new();scene.add_child(camera);camera.current=true
 var marker:=Waypoint.new();scene.add_child(marker)
 var old:=Label3D.new();old.text=marker.label.text;old.font_size=marker.label.font_size;old.outline_size=marker.label.outline_size;old.billboard=BaseMaterial3D.BILLBOARD_ENABLED;scene.add_child(old)
 await process_frame
 for d in [0.2,0.5,1.0,2.0,3.0,5.0,8.0,15.0,30.0]:
  camera.position=marker.label.global_position+Vector3(0,0,d)
  marker._process(0.016)
  old.pixel_size=clampf(d*0.00112,0.0005,0.006)
  await process_frame
  var wanted:=Vector3.ONE*(old.pixel_size/0.006)
  check(marker.label.scale.is_equal_approx(wanted),"same scale at %sm"%d)
  check(is_equal_approx(marker.label.pixel_size,0.006),"glyph pixel_size constant at %sm"%d)
  var old_bounds:=old.get_aabb().size
  var new_bounds:=marker.label.get_aabb().size*marker.label.scale
  check(old_bounds.distance_to(new_bounds)<0.00005,"same world-space bounds at %sm"%d)
 check(marker.label.billboard==BaseMaterial3D.BILLBOARD_ENABLED and not marker.label.no_depth_test,"billboard and occlusion preserved")
 marker.mark_done()
 check(not marker.label.visible and not marker.ring.visible and not marker.orb.visible and not marker.beam.visible,"completed marker hidden")
 print("WAYPOINT_TRANSFORM_GATE %d/%d"%[checks-failures,checks])
 quit(1 if failures else 0)

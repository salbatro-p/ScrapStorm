extends SceneTree
const Main=preload("res://main.tscn")
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter()
 for i in 1500:
  if game.state=="chapter":break
  await process_frame
 if game.state!="chapter":quit(2);return
 var rows:Array[String]=[]
 for c:CollisionShape3D in game.world._generated.find_children("*","CollisionShape3D",true,false):
  if c.shape==null:continue
  var fields:Dictionary={}
  for property in ["size","radius","height","points","data","plane"]:
   if property in c.shape:fields[property]=str(c.shape.get(property))
  rows.append(JSON.stringify({"shape":c.shape.get_class(),"fields":fields,"position":str(c.global_position),"basis":str(c.global_basis),"disabled":c.disabled,"owner_class":c.get_parent().get_class()}))
 rows.sort()
 var payload:Dictionary={"colliders":rows,"spawn":str(game.sector_data.spawn),"objectives":str(game.sector_data.objective_positions),"enemy_positions":str(game.sector_data.enemy_positions),"bounds":str(game.sector_data.bounds)}
 var body:=JSON.stringify(payload)
 print("MERIDIAN_STRUCTURE_SIGNATURE ",body.sha256_text()," colliders=",rows.size()," report=",JSON.stringify(game.world.build_report))
 game.queue_free();await process_frame;OS.delay_msec(600);await process_frame;quit(0)

extends SceneTree
const Main=preload("res://main.tscn")
var games:=[0,2,4,5,8,10,12,14,16,18,20]
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=Main.instantiate();root.add_child(game)
 var args=OS.get_cmdline_user_args()
 var out:String=args[0] if args.size()>0 else "user://"
 var profile:String=args[1] if args.size()>1 else "performance"
 DirAccess.make_dir_recursive_absolute(out)
 for sector in ([] if "--roof-only" in args else ([1,2,3] if "--focus-foreground" in args else range(11))):
  var chapter:int=games[sector]
  print("BEGIN_SECTOR ",sector," state ",game.state)
  var snap={"version":1,"chapter":chapter,"ending":"awaken" if chapter>=10 else "","afterlight_decision":"transmit" if chapter>=11 else "","harbor_decision":"blueprints" if chapter>=13 else "","meridian_decision":"broadcast" if chapter>=15 else "","cinder_decision":"cadence" if chapter>=17 else "","foundry_decision":"share_forms" if chapter>=19 else "","has_checkpoint":true,"upgrades":{},"graphics":profile}
  var restored=game.campaign.restore(snap)
  if not restored:printerr("INVALID REVIEW FIXTURE ",chapter);quit(2);return
  print("RESTORED ",restored," ",game.campaign.chapter);game._start_chapter();print("REQUESTED ",game.state)
  for i in 450:
   if game.state=="chapter":break
   if i%60==0:print("WAIT_CHAPTER ",i," ",game.state)
   await process_frame
  if game.state!="chapter":printerr("NO CHAPTER");quit(2);return
  game.hud.action.emit("chapter_begin",null)
  while game.state!="play":await process_frame
  if game.world._sector!=sector:printerr("WRONG SECTOR",game.world._sector);quit(3);return
  for i in range(8):await process_frame
  game.player.pitch=.03;game.player.camera_pivot.rotation.x=.03
  for i in range(4):await process_frame
  await RenderingServer.frame_post_draw
  var image:Image=root.get_texture().get_image()
  var result:=image.save_png(out+"/%02d.png"%sector)
  print("FRAME ",sector," ",result," ",game.player.camera.global_transform," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
  game.player.pitch=.35;game.player.camera_pivot.rotation.x=.35
  for i in range(4):await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/%02d_up.png"%sector)
  game.player.pitch=-.36;game.player.camera_pivot.rotation.x=-.36
  for i in range(4):await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/%02d_down.png"%sector)
 if "--focus-foreground" in args:game.queue_free();quit();return
 # Actual chapter 2 entry is the story-dependent breached-roof state.
 game.campaign.restore({"version":1,"chapter":1,"ending":"","has_checkpoint":true,"upgrades":{},"graphics":profile})
 game._start_chapter()
 while game.state!="chapter":await process_frame
 game.hud.action.emit("chapter_begin",null)
 while game.state!="play":await process_frame
 game.player.pitch=1.18;game.player.camera_pivot.rotation.x=1.18
 for i in range(6):await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+"/11_roof_reveal.png")
 print("ROOF_FRAME ",game.player.camera.global_transform)
 game.queue_free();quit()

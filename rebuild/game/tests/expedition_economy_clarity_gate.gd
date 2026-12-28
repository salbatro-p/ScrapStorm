extends "res://tests/field_record_gate.gd"
## Actual replay recovery updates the HUD, menu and independent saved counts.
func has_label_text(node:Node,needle:String)->bool:
 if node is Label and node.is_visible_in_tree() and needle in node.text:return true
 for child in node.get_children():
  if has_label_text(child,needle):return true
 return false
func run()->void:
 var c:=Campaign.new()
 check(c.expedition_stats().is_empty(),"fresh archive exposes no sectors")
 check(c.restore({"version":1,"chapter":0,"upgrades":{},"has_checkpoint":true}),"early checkpoint")
 check(c.expedition_stats().keys()==[0] and c.expedition_stat(7).is_empty(),"future totals never exposed")
 check(c.expedition_stat(0)=={"recovered":0,"total":Catalog.available(0,0).size()+1},"early total uses actually available records only")
 var source:=OS.get_environment("SCRAPSTORM_EARNED_SAVE")
 var hash:=FileAccess.get_sha256(source)
 check(c.load_at(source) and c.expedition_stats().size()==8,"earned eight-sector save")
 check(c.expedition_stat(7)=={"recovered":0,"total":3},"Meridian two records and one echo")
 check(c.save_at(),"copy earned source to isolated storage")
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null);await ticks(4)
 check(game.hud._expedition_stats==c.expedition_stats(),"real menu state matches independent save totals")
 game.hud.action.emit("expedition_begin",7);await ticks(6);game.hud.action.emit("cinematic_skip",null);await ticks(5)
 check(game.state=="play","actual live Expedition")
 check(game.hud._expedition_active and game.hud._expedition_discoveries==0 and game.hud._expedition_saved_scrap==0,"fresh transient run summary")
 check(has_label_text(game.hud._frame,"RUN SCRAP"),"actual game run currency label")
 var starting_scrap:int=game.campaign.scrap
 var starting_upgrades:Dictionary=game.campaign.upgrades.duplicate()
 var permanent_reward:=0
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 game._refresh_hud()
 check(game.hud._data.objective_done==0 and game.hud._data.objective_total==3,"actual expedition progress starts 0/3")
 check(game.hud._data.objective=="Recover missed records","actual contextual objective")
 game.challenge_score=9;game._refresh_hud()
 check(game.hud._data.objective_done==0,"injected challenge score cannot misrepresent discovery progress")
 build_grid(7)
 for marker in game.bonus_markers.duplicate():
  check(await walk(marker),"ordinary player input reaches discovery")
  if game._nearest_interaction()!=marker:check(false,"production interaction does not select marker");continue
  var reward:int=Catalog.find(str(marker.get_meta("field_record_id"))).reward if marker.has_meta("field_record_id") else 7
  game.hud.action.emit("interact",null);await ticks(6);game._refresh_hud()
  permanent_reward+=reward
  check(game.expedition_discoveries==recovered+1 and game.expedition_saved_scrap==permanent_reward,"only verified discovery adds permanent tally")
  var saved:=Campaign.new();check(saved.load_at() and saved.scrap==starting_scrap+permanent_reward,"separate real checkpoint reward amount")
  recovered+=1
  check(game.hud._data.objective_done==recovered and game.hud._data.objective_total==3 and marker.completed,"native HUD actual recovered progress "+str(recovered)+"/3")
 check(game.hud._data.objective=="Archive complete · Explore freely","completion does not close exploration")
 var disk:=Campaign.new();check(disk.load_at() and disk.expedition_stat(7)=={"recovered":3,"total":3},"actual independent checkpoint confirms full journal")
 game.hud.action.emit("pause",null);await ticks(3)
 check(has_label_text(game.hud._frame,"%d discoveries · +%d scrap saved to story"%[recovered,permanent_reward]),"exact visible pause summary")
 check(has_label_text(game.hud._frame,"Combat salvage and workshop upgrades reset on return."),"explicit temporary currency policy")
 game.hud.action.emit("shop",null);await ticks(3)
 check(has_label_text(game.hud._frame,"Expedition funds and upgrades are for this run only."),"actual workshop policy")
 var chosen:=""
 for id in Campaign.UPGRADES.keys():
  if int(game.campaign.upgrades.get(id,0))<int(Campaign.UPGRADES[id].limit) and game.campaign.scrap>=int(Campaign.UPGRADES[id].cost)*(int(game.campaign.upgrades.get(id,0))+1):chosen=id;break
 check(not chosen.is_empty(),"earned run funds can buy available upgrade")
 if not chosen.is_empty():
  var before:int=int(game.campaign.upgrades.get(chosen,0))
  game.hud.action.emit("buy",chosen);await ticks(3)
  check(int(game.campaign.upgrades.get(chosen,0))==before+1,"actual upgrade purchase during expedition")
 var disk_after:=Campaign.new()
 check(disk_after.load_at() and disk_after.upgrades==starting_upgrades and disk_after.scrap==starting_scrap+permanent_reward,"temporary upgrade never changes story funds or upgrades")
 game.hud.action.emit("menu",null);await ticks(3)
 check(game.campaign.scrap==starting_scrap+permanent_reward and game.campaign.upgrades==starting_upgrades and not game.hud._expedition_active,"return restores permanent economy and clears UI context")
 game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null);await ticks(3)
 check(game.hud._expedition_stats[7]=={"recovered":3,"total":3},"real menu shows completed archive after returning")
 check(FileAccess.get_sha256(source)==hash,"earned source checkpoint unchanged")
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("EXPEDITION_ECONOMY_CLARITY_GATE ",checks-fails,"/",checks," meters=",meters)
 quit(1 if fails else 0)

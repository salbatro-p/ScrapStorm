extends Node3D
## Real Main sector and HUD render fixture, not gameplay completion.
const Main=preload("res://main.tscn")
const Hud=preload("res://ui/hud.gd")
const Safe=preload("res://ui/safe_area.gd")
class ReviewHud extends Hud:
 var native_insets:=false
 func _safe_viewport_rect(full:Vector2)->Rect2:
  if not native_insets:return Rect2(Vector2.ZERO,full)
  return Safe.project_rect(full,Vector2(2408,1080),Rect2i(0,0,2273,1080),true)
var game:Node
var stage:=0
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 # The rendered widgets remain the production HUD; only the second
 # group's reported native insets are injected via the same projection.
 game.remove_child(game.hud);game.hud.queue_free()
 game.hud=ReviewHud.new();game.add_child(game.hud);game.hud.action.connect(game._action)
 game.touch_enabled=true;game.hud.set_touch_controls(true)
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","has_checkpoint":true,"upgrades":{"chronometer":1,"meteor":1},"scrap":280,"graphics":"performance"})
 game._start_chapter()
 for i in 1200:
  if game.state=="chapter":break
  await get_tree().process_frame
 if game.state!="chapter":print("TOUCH_VISUAL_ERROR no sector");return
 game._set_state("pause");game.set_process(false)
 print("TOUCH_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func sample()->void:
 if stage>=24:busy=false;return
 game.hud.native_insets=stage>=12
 var setting:=stage%12
 var lang: String="en" if setting<6 else "ar"
 var kind: String=["display","game-right","game-left","expeditions","pause","shop"][setting%6]
 game.campaign.language=lang;game.hud.set_language(lang)
 game.hud.set_runtime_preferences({"touch_layout":"left_aim" if kind=="game-left" else "right_aim"})
 game.hud.set_expedition_context(kind in ["game-right","game-left","pause","shop"],2,23)
 match kind:
  "display":game.hud.restore_settings_view("menu","display")
  "game-right","game-left":
   game.hud.show_game()
   game.hud.update_hud({"hp":100,"max_hp":100,"energy":100,"max_energy":100,"scrap":280,"chapter":16,"objective":"Recover missed records" if lang=="en" else "استعد السجلات الفائتة","chapter_title":"Expedition" if lang=="en" else "رحلة استكشاف","sector":"Meridian Vault" if lang=="en" else "خزانة الزوال","objective_done":2,"objective_total":3,"prompt":"Verify receiver" if lang=="en" else "تحقق من المستقبل","unlocks":{"slow":true,"meteor":true,"thread":true,"prism":true}})
  "expeditions":game.hud.show_expeditions(game.campaign.expedition_sectors(),game.campaign.expedition_stats())
  "pause":game.hud.show_pause()
  "shop":game.hud.show_shop(game.campaign.shop_items(),game.campaign.scrap)
 for i in 4:await RenderingServer.frame_post_draw
 print("TOUCH_VISUAL_FRAME ",JSON.stringify({"id":stage,"kind":kind,"lang":lang,"viewport":str(get_viewport().get_visible_rect().size),"layout":game.hud.touch_layout,"expedition":game.hud._expedition_active,"native_insets":game.hud.native_insets,"compact":game.hud._compact_touch_targets()}))
 stage+=1;busy=false

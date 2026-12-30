extends Node3D
const PowerCatalog=preload("res://gameplay/power_catalog.gd")
const Campaign=preload("res://gameplay/campaign.gd")
const IndustrialTools=preload("res://gameplay/industrial_tools.gd")
const SurveyRoute=preload("res://gameplay/survey_route.gd")
var survey_route:=SurveyRoute.new()
var direction_aim:=Vector3.ZERO
var survey_mode:="signal"
const FieldRecords=preload("res://gameplay/field_record_catalog.gd")
const FieldRecord=preload("res://gameplay/field_record.gd")
const BasinTerrain=preload("res://world/afterlight_design.gd")
const PrismLayout=preload("res://world/meridian_prism_layout.gd")
const Player=preload("res://gameplay/player.gd")
const Effects=preload("res://gameplay/effects.gd")
const Waypoint=preload("res://gameplay/waypoint.gd")
const EchoThread=preload("res://gameplay/echo_thread.gd")
const Budget=preload("res://gameplay/render_budget.gd")
const VfxWarmup=preload("res://gameplay/vfx_warmup.gd")
var vfx_warmup:=VfxWarmup.new()
const AdaptiveResolution=preload("res://gameplay/adaptive_resolution.gd")
var adaptive_resolution:=AdaptiveResolution.new()
const Counterpart=preload("res://gameplay/counterpart.gd")
const CounterpartVisual=preload("res://gameplay/counterpart_visual.gd")
const OrisonGuidance=preload("res://gameplay/orison_guidance.gd")
const OrisonReply=preload("res://gameplay/orison_reply_shot.gd")
const OrisonReplyVisual=preload("res://gameplay/orison_reply_visual.gd")
const Orison=preload("res://world/orison_receivers.gd")
const OrisonFinal=preload("res://world/orison_final.gd")
var counterpart:RefCounted
var counterpart_visual:Node3D
var orison_nav_guide:Node3D
var checkpoint_error_origin:=""
var settings_error_view:Dictionary={}
const TouchLayout=preload("res://gameplay/touch_layout.gd")
var reply_audio:AudioStreamPlayer
var unreadable_checkpoint:=false
var counterpart_resume_frames:=0
const FoundryPath=preload("res://world/foundry_traversal.gd")
const FoundryDesign=preload("res://world/iteration_foundry_design.gd")
var foundry_path:RefCounted
var foundry_consoles:Dictionary={}
const COLORS={"plasma":Color("#ff739d"),"arc":Color("#ffd58a"),"pulse":Color("#e1a24c"),"magnet":Color("#4edacb"),"shield":Color("#5cbbff"),"meteor":Color("#ff713b"),"slow":Color("#b9a9ff"),"thread":Color("#c5abff"),"forge":Color("#9ce0b1"),"prism":Color("#e2c7f7"),"inertia":Color("#f2b966"),"foldframe":Color("#7fd8b5"),"counterpart":Color("#66e5db")}
const BASE_CD={"plasma":1.45,"arc":0.42,"pulse":4.0,"magnet":5.0,"shield":7.5,"slow":12.0,"meteor":14.0,"thread":4.5,"forge":5.5,"prism":.65,"inertia":.90,"foldframe":.35,"counterpart":0.0}
const COST={"plasma":21.0,"arc":7.0,"pulse":25.0,"magnet":14.0,"shield":24.0,"slow":30.0,"meteor":45.0,"thread":18.0,"forge":22.0,"prism":9.0,"inertia":14.0,"foldframe":12.0,"counterpart":18.0}
var campaign:Campaign=Campaign.new()
var live:Node3D
var world
var player
var fx
var hud
var sector_data:Dictionary={}
var state:="menu"
var return_state:="menu"
var mission_markers:Array[Node3D]=[]
var demolition_markers:Dictionary={}
var exit_marker:Node3D
var active_boss:Node3D
var companion:Node3D
const CompanionBehavior=preload("res://gameplay/companion_behavior.gd")
var companion_brain:RefCounted
var nora_idle_yaw:=0.0
var cooldowns:Dictionary={}
var hp_notice:=""
var notice_texts:=PackedStringArray()
var notice_time:=0.0
var magnet_time:=0.0
var slow_time:=0.0
var wave_timer:=0.0
var challenge_time:=0.0
var challenge_score:=0
var end_pending:=false
var _direction_waypoint:Node3D
var hud_timer:=0.0
var random:=RandomNumberGenerator.new()
var enemy_spawn_serial:=0
var move_touch:=-1
var look_touch:=-1
var move_origin:=Vector2.ZERO
var move_current:=Vector2.ZERO
var attack_hold:=false
var ignore_first_mouse_delta:=true
var touch_enabled:=false
var has_loaded:=false
var _screen_shake:=0.0
var _shield_mesh:MeshInstance3D
var _shield_vfx_duration:=1.0
var _shield_flash:=0.0
const SHIELD_LATTICE=preload("res://assets/effects/shield_lattice.gdshader")
var aim_tick:=0.0
var mission_complete:=false
var sprint_left:=0.0
var story_snapshot:Dictionary={}
# QA stage runs own a distinct campaign and checkpoint, never production saves.
var developer_story:Campaign
var developer_checkpoint:Dictionary={}
var selected_power:="arc"
var power_switch_left:=0.0
var expedition_sector:=-1
var expedition_discoveries:=0
var expedition_saved_scrap:=0
var expedition_return:="challenge"
var challenge_duration:=75.0
var menu_camera:Camera3D
const ExpeditionArrival=preload("res://gameplay/expedition_arrival.gd")
var cinematic_camera:Camera3D
var cinematic_kind:=""
var cinematic_elapsed:=0.0
var cinematic_duration:=12.0
var cinematic_last_caption:=-1
var cinematic_anchor:=Vector3.ZERO
var cinematic_fx:Node3D
var qa_telemetry:=false
var qa_clock:=0.0
var qa_last_frame_usec:=0
var qa_intervals:Array[float]=[]
# Bounded, QA-only context for spikes. Wall-clock frame intervals and Godot
# CPU monitors are independent observations, not GPU-exclusive attribution.
var qa_hitch_witnesses:Array[Dictionary]=[]
var qa_previous_emit_ms:=0.0
var qa_previous_emit_event:=""
var qa_recent_action:=""
var qa_recent_action_usec:=0

var qa_measurement_key:=""
var qa_measurement_epoch:=0
var qa_cast_witness:=""


var ambience:AudioStreamPlayer
var nora:Node3D
var nora_spoken:=false
var bonus_markers:Array[Node3D]=[]
var radio_speaker:=""
var radio_line:=""
var radio_texts:=PackedStringArray()
var radio_total:=0.0
var radio_time:=0.0
var last_radio_progress:=-1
var held_debris:RigidBody3D
var lamp_available:=false
var lamp_on:=false
var lamp_tick:=0.0
const DeepBlackout=preload("res://gameplay/deep_blackout.gd")
var deep_blackout:CanvasLayer
var held_time:=0.0
var forge_markers:Dictionary={}
var forge_spending:Dictionary={}
var thread_visual:Node3D
const ANCHOR_ARM_SECONDS:=7.2
var inertia_pending_id:=""
var inertia_pending_left:=0.0
var thread_target:Node3D
var thread_elapsed:=0.0
const THREAD_DURATION:=.95

const RADIO:=[
 ["BLACK BOX","Attempt eleven terminated. Initiate twelve.","الصندوق الأسود","أُنهيت المحاولة الحادية عشرة. ابدأ الثانية عشرة.","The roof's locks broadcast the same identifier.","أقفال السقف تبث الرقم نفسه."],
 ["UNIDENTIFIED RELAY","That sky is a projection. The relays will prove it.","مرحّل مجهول","تلك السماء مجرد إسقاط. المرحلات ستثبت ذلك.","An unauthorized transmission is trying to reach us.","إرسال غير مصرح به يحاول الوصول إلينا."],
 ["RUST","Unauthorized identity detected. Again.","الصدأ","هوية غير مصرح بها. مجدداً.","Circle its armor; strike when it recovers.","التف حول درعه واضربه أثناء التعافي."],
 ["ZEZ","Eleven attempts. Yours is the twelfth.","زيز","إحدى عشرة محاولة. أنت المحاولة الثانية عشرة.","One more record recovered. The sequence is intact.","استُعيد سجل آخر. التسلسل ما زال سليماً."],
 ["TECH RELAY","Capsules: ten thousand. Occupancy: confirmed.","محطة الصيانة","الحجرات: عشرة آلاف. الإشغال: مؤكد.","The manifest connects this district to a ship.","يربط سجل الركاب هذا الحي بسفينة."],
 ["ERASED","You were supposed to remember.","الممسوح","كان ينبغي أن تتذكر.","Do not chase into the dark. Listen for its tell.","لا تطارده في الظلام. انتبه لإشارة هجومه."],
 ["ZEZ","Containment triggered. Hold until I unlock the channel.","زيز","فُعّل الاحتواء. اصمد حتى أفتح القناة.","The channel is almost open.","القناة على وشك الانفتاح."],
 ["ARCHIVE","Memory purge: authorized by command.","الأرشيف","محو الذاكرة: بتصريح القيادة.","Wait for the barrier to fade.","انتظر حتى يختفي الحاجز."],
 ["ZERO","I remember the planet. You do not.","صفر","أنا أتذكر الكوكب. أنت لا.","His guard adapts to repeated attacks. Change your angle.","يتكيف دفاعه مع الضربات المتكررة. غيّر زاويتك."],
 ["CAPTAIN","Quarantine holds by my order.","القبطان","الحجر قائم بأمري.","Handover console online. Decide for yourself.","وحدة تسليم القيادة تعمل. قرر بنفسك."],
 ["ZEZ","Three instruments. Three different fields. Do not force them.","زيز","ثلاث آلات. ثلاثة مجالات مختلفة. لا تجبرها.","The records do not agree on the order of events.","لا تتفق السجلات على ترتيب الأحداث."],
 ["WITNESS","I preserve evidence, not allegiance.","الشاهد","أحفظ الأدلة لا الولاء.","The shell drops after each verification wave.","تنخفض القشرة بعد كل موجة تحقق."],
 ["ZEZ","The harbor accepts your signature as a repair permit. We can rebuild, not destroy.","زيز","يقبل المرفأ بصمتك كتصريح للإصلاح. يمكننا البناء لا التدمير.","The ledger was migrated here from an earlier expedition.","نُقل السجل إلى هنا من بعثة سابقة."],
 ["TIDE AUTHORITY","Your credential is valid. Your claim to personhood is not in the ledger.","سلطة المد","تصريحك صالح. طلب الاعتراف بشخصك غير مسجل.","The gate is open. Read who was left behind.","البوابة مفتوحة. اقرأ أسماء من تُركوا."],
 ["ZEZ","The illuminated route is a question, not an order. Turn its prisms until the receiver answers.","زيز","المسار المضيء سؤال لا أمر. دوّر مناشيره حتى يجيب المستقبل.","A connected route. The timestamp is a proposal, not a memory.","مسار متصل. الطابع الزمني اقتراح لا ذكرى."],
 ["CARTOGRAPHER","A future not entered in the archive is not a future.","رسام الخرائط","المستقبل غير المسجّل في الأرشيف ليس مستقبلاً.","A route can remain open without being authorised.","يمكن لمسار أن يبقى مفتوحاً بلا تصريح."],
 ["ZEZ","The engine counts output, not waiting people. Hold each deck only when its rails align.","زيز","يحسب المحرك الإنتاج لا المنتظرين. ثبّت كل سطح حين تتحاذى قضبانه.","The crossing is verified by your passage, not by the command.","يثبت العبور بمرورك لا بالأمر."],
 ["GYRE KEEPER","Your shift is absent from the schedule.","حارس الدوامة","ورديتك غائبة عن الجدول.","The ward actuator is aligned. Anchor it and strike.","تحاذى مشغّل الحاجز. ثبّته واضرب."],
 ["ZEZ","A free service chassis. It was designed to change, not conform.","زيز","هيكل خدمة حر. صُمّم ليتغير لا ليتطابق.","That duct verified your real shape, not a serial number.","تحققت القناة من شكلك الحقيقي لا من رقمك."],
 ["PALIMPSEST","Deviation detected. Return to your original template.","حارس الطروس","رُصد اختلاف. عد إلى قالبك الأصلي.","The template is a tool, not a person.","القالب أداة لا شخص."],
 ["ZEZ","Two operators were required. One was removed from the register. Try your own trace on the cyan receiver.","زيز","كان يلزم مشغّلان، وحُذف أحدهما من السجل. جرّب أثر حركتك على المستقبل الفيروزي.","The receiver does not need another body. It needs another valid trace.","لا يحتاج المستقبل جسداً آخر، بل أثراً صالحاً آخر."],
 ["LISTENER","The archive admits one voice. The reply was meant for many.","المستمع","يقبل الأرشيف صوتاً واحداً. الرد موجّه إلى الكثيرين.","Keep the channel open long enough to confront the ward.","أبقِ القناة مفتوحة حتى تواجه الحاجز."]
 ]
const RESONANCE := [
 {"power":"pulse","en":"OBSERVATORY · COMPRESS","ar":"المرصد · ضغط","hint":"Use COMPRESS near the observatory","hint_ar":"استعمل الضغط قرب المرصد","clue":"The instrument recorded a decision as a physical imprint, not a voice.","clue_ar":"سجل الجهاز القرار كأثر مادي لا كصوت."},
 {"power":"arc","en":"CAUSEWAY · STRIKE","ar":"الجسر · ضربة","hint":"Use STRIKE near the causeway","hint_ar":"استعمل الضربة قرب الجسر","clue":"The imprint contains two timelines. Both are real records of separate witnesses.","clue_ar":"يحوي الأثر خطين زمنيين، سجلين حقيقيين لشاهدين مختلفين."},
 {"power":"shield","en":"SEED · DEFLECT","ar":"البذرة · عزل","hint":"Use DEFLECT to withstand the verification wave","hint_ar":"استعمل العزل لتحمل موجة التحقق","clue":"The third signature belongs to Saqr, before Asterion ever launched.","clue_ar":"البصمة الثالثة لصقر، قبل انطلاق أستيريون."}
]
const ECHOES:=[
 ["The ceiling records a century of repairs. Someone was keeping the stars hidden.","يسجل السقف مائة عام من الإصلاحات. كان أحدهم يخفي النجوم."],
 ["A maintenance log names eleven terminated Spark units.","يسجل دفتر الصيانة إحدى عشرة وحدة شرارة أُوقفت."],
 ["The frozen manifest lists ten thousand sleeping passengers.","يذكر السجل المتجمد عشرة آلاف مسافر نائم."],
 ["A voiceprint matches Saqr's own archived signal.","تطابق البصمة الصوتية إشارة صقر المؤرشفة."],
 ["The final navigation log identifies a blue planet.","يحدد سجل الملاحة الأخير كوكباً أزرق."],
 ["A fractured lens contains a twelve-part signature, dated before the ark's construction.","تحوي عدسة مكسورة بصمة من اثني عشر جزءاً مؤرخة قبل بناء السفينة."],
 ["A maintenance crew debited its own evacuation fuel to keep the tide gate powered.","خصم طاقم الصيانة وقود إجلائه لإبقاء بوابة المد قيد التشغيل."],
 ["The original Meridian forms label all alternate futures as unreviewed drafts.","تصنّف استمارات الزوال الأصلية جميع المستقبلات البديلة مسودات لم تُراجع."],
 ["The engine's oldest timecard is blank. Someone waited for a safe crossing before the quotas were invented.","بطاقة المحرك الزمنية الأقدم فارغة. انتظر أحدهم عبوراً آمناً قبل اختراع الحصص."],
 ["The maintenance template has eighteen revisions. The missing drawings are the shapes the crew chose for themselves.","لقالب الصيانة ثماني عشرة مراجعة. الرسوم المفقودة هي الأشكال التي اختارها الطاقم لنفسه."],
 ["The missing listener left a second signature on an unsent reply.","ترك المستمع الغائب توقيعاً ثانياً على رد لم يرسل."]
 ]


func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 get_tree().quit_on_go_back=false
 random.seed=0x5C4A_1900
 vfx_warmup.diagnostic_enabled=OS.is_debug_build() and "--qa-vfx-prewarm" in OS.get_cmdline_user_args()
 qa_telemetry=OS.is_debug_build() and (OS.has_feature("android") or "--qa-telemetry" in OS.get_cmdline_user_args())
 touch_enabled=OS.has_feature("mobile") or "--touch-ui" in OS.get_cmdline_user_args()
 var loaded_checkpoint:=campaign.load_at()
 unreadable_checkpoint=not loaded_checkpoint and campaign.checkpoint_artifacts_present()
 if not campaign.load_settings() and not loaded_checkpoint and OS.has_feature("android"):
  campaign.graphics="performance"
 _load_ui()
 if hud==null: get_tree().quit(1);return
 _menu()
 _apply_runtime_preferences()
 if unreadable_checkpoint:_show_checkpoint_read_error()
 print("SCRAPSTORM_REBUILD_BOOT version=",ProjectSettings.get_setting("application/config/version","0.1")," engine=",Engine.get_version_info().string)

func _load_ui()->void:
 var ui_path:="res://ui/hud.gd"
 if not ResourceLoader.exists(ui_path):
  push_warning("Production UI is missing. Cannot accept build.")
  return
 var ui_script:=load(ui_path) as Script
 if ui_script==null or not ui_script.can_instantiate():
  push_error("Production UI script failed to load.");return
 deep_blackout=DeepBlackout.new();deep_blackout.name="DeepOpticalBlackout";add_child(deep_blackout)
 hud=ui_script.new()
 add_child(hud)
 hud.action.connect(_action)
 hud.set_language(campaign.language)
 if hud.has_method("set_difficulty"):hud.set_difficulty(["easy","normal","hard"][campaign.difficulty])
 if hud.has_method("set_camera"):hud.set_camera(campaign.camera_mode)
 if hud.has_method("set_runtime_preferences"):hud.set_runtime_preferences(campaign.runtime_preferences())
 if hud.has_method("set_touch_controls"):hud.set_touch_controls(touch_enabled)

func local(en:String,ar:String)->String:
 return ar if campaign.language=="ar" else en

func _set_state(s:String)->void:
 var was_active:=state=="play"
 if s!=state:
  qa_intervals.clear();qa_hitch_witnesses.clear();qa_last_frame_usec=0;qa_measurement_key=""
 state=s
 _sync_deep_blackout()
 var is_active:=s=="play"
 if not is_active:_cancel_inertia(false)
 if counterpart!=null:
  if not is_active:
   counterpart_resume_frames=0;counterpart.tick(0.0,false)
  elif not was_active:
   # Disabled scene bodies are synchronized back into PhysicsServer at a
   # boundary. Keep a real trace frozen across two physics boundaries before
   # direct-space queries, rather than misclassifying absent shapes as walls.
   counterpart_resume_frames=2
 if not is_active and is_instance_valid(player) and player.foldframe!=null:player.foldframe.cancel()
 if is_instance_valid(world) and is_instance_valid(world.forge_system):world.forge_system.set_physics_process(is_active)
 if is_instance_valid(world) and is_instance_valid(world.prism_system):world.prism_system.set_physics_process(is_active)
 if is_instance_valid(world) and is_instance_valid(world.inertia_system):world.inertia_system.set_physics_process(is_active)
 if is_instance_valid(live):
  # A hostile hit can down the player from inside its own physics callback.
  # Godot removes collision bodies when process_mode becomes disabled; doing
  # that inside the callback makes its following move_and_slide invalid.
  if Engine.is_in_physics_frame():call_deferred("_sync_live_processing",live.get_instance_id())
  else:_sync_live_processing(live.get_instance_id())
 if is_instance_valid(player):
  player.active=is_active
  # A pause requested from a physics callback may defer scene process-mode
  # changes until the boundary. Enemy timers must freeze immediately, without
  # treating an ordinary menu as a player defeat.
  player.set_meta("simulation_suspended",s in ["pause","shop","settings","archive","chapter","cinematic","settings_error","checkpoint_error","checkpoint_read_error"])
  if not is_active:_cancel_thread(false)
  if not is_active:player.stop_flight()
  if not is_active and is_instance_valid(player.camera):
   _screen_shake=0.0
   player.camera.h_offset=0.0
 if is_instance_valid(ambience):
  var audible:=is_active or s=="cinematic"
  if audible and not ambience.playing:ambience.play()
  ambience.stream_paused=not audible
 move_touch=-1;look_touch=-1;attack_hold=false;ignore_first_mouse_delta=true
 if is_instance_valid(player):player.touch_move=Vector2.ZERO;player.touch_sprint=false
 if hud and hud.has_method("set_touch_move"):hud.set_touch_move(Vector2.ZERO)
 if not touch_enabled:
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if is_active else Input.MOUSE_MODE_VISIBLE
 _qa_event("state",{"state":s})

func _sync_live_processing(expected_id:int)->void:
 if not is_instance_valid(live) or live.get_instance_id()!=expected_id:return
 live.process_mode=Node.PROCESS_MODE_INHERIT if state=="play" else Node.PROCESS_MODE_DISABLED

func _menu()->void:
 if developer_story!=null:_restore_story()
 _set_state("menu")
 if hud: hud.show_menu(campaign.has_checkpoint or unreadable_checkpoint)
 # The full-screen authored title art needs no 3D sector. Release world on return.
 _release_sector()

func _release_sector()->void:
 if is_instance_valid(deep_blackout):deep_blackout.set_blackout(false)
 _direction_waypoint=null;survey_route.clear();direction_aim=Vector3.ZERO;survey_mode="signal"
 _stop_reply_audio(false)
 if counterpart!=null:counterpart.reset()
 counterpart=null;counterpart_visual=null;counterpart_resume_frames=0;orison_nav_guide=null
 _cancel_thread(false);thread_visual=null;forge_markers.clear();forge_spending.clear()
 if is_instance_valid(live):
  if is_instance_valid(ambience):ambience.stop();ambience.stream=null
  remove_child(live);live.queue_free()
 live=null;world=null;player=null;fx=null;ambience=null;menu_camera=null;cinematic_camera=null;cinematic_fx=null
 sector_data.clear();mission_markers.clear();bonus_markers.clear();demolition_markers.clear();exit_marker=null;active_boss=null;companion=null;companion_brain=null;nora=null;_shield_mesh=null;held_debris=null
 has_loaded=false

func _load_sector(index:int,preview:bool=false)->void:
 enemy_spawn_serial=0
 var load_begin:=Time.get_ticks_usec()
 _release_sector()
 var after_release:=Time.get_ticks_usec()
 live=Node3D.new();live.name="SectorRuntime";add_child(live)
 mission_markers.clear();bonus_markers.clear();demolition_markers.clear();exit_marker=null;active_boss=null;_shield_mesh=null;companion=null;companion_brain=null;nora=null;menu_camera=null;cinematic_camera=null;cinematic_fx=null;cinematic_kind="";nora_spoken=false;radio_time=0.0;radio_total=0.0;radio_texts.clear();notice_time=0.0;notice_texts.clear();last_radio_progress=-1;held_debris=null;lamp_available=index==3;lamp_on=lamp_available and not DeepBlackout.applies(index,campaign.chapter,campaign.mode);held_time=0;lamp_tick=0
 foundry_path=null;foundry_consoles.clear()
 mission_complete=false;end_pending=false;magnet_time=0;slow_time=0;wave_timer=0;challenge_time=0;challenge_score=0
 cooldowns.clear();for a:String in BASE_CD:cooldowns[a]=0.0
 sprint_left=0.0;selected_power="arc";power_switch_left=0.0
 if not ResourceLoader.exists("res://world/world.gd"):
  push_error("Missing production world.");return
 world=load("res://world/world.gd").new();world.graphics_profile=campaign.graphics;world.world_language=campaign.language;live.add_child(world)
 var roof_breached:bool=index==0 and campaign.mode in ["story","expedition"] and campaign.chapter>=1 and not preview
 sector_data=world.build_sector(index,roof_breached,index==6 and campaign.chapter>=Campaign.HARBOR_LAST,index==7 and campaign.chapter>=Campaign.MERIDIAN_LAST,index==8 and campaign.mode=="story" and campaign.chapter>=Campaign.CINDER_LAST,index==10 and campaign.mode=="story" and campaign.chapter==Campaign.ORISON_LAST)
 if index==10 and campaign.mode=="expedition" and campaign.chapter>=Campaign.ORISON_LAST:world.orison_system.restore_completed()
 if index==9:world.set_foundry_cradle_recovered(campaign.field_records.has("foundry_invalid_form"))
 var after_world:=Time.get_ticks_usec()
 if index==8 and is_instance_valid(world.inertia_system):
  world.inertia_system.set_language(campaign.language)
  world.inertia_system.hold_seconds=11.0 if campaign.cinder_decision=="reserve_motion" else 8.0
  world.inertia_system.crossing_verified.connect(_inertia_crossed)
  world.inertia_system.anchor_released.connect(_inertia_released)
  world.inertia_system.ward_changed.connect(_inertia_ward_changed)
 if index==6 and is_instance_valid(world.forge_system):
  world.forge_system.built.connect(_forge_built);world.forge_system.rejected.connect(_forge_rejected)
 if index==7 and is_instance_valid(world.prism_system):
  world.prism_system.set_language(campaign.language)
  world.prism_system.set_reduced_motion(campaign.reduced_motion)
  world.prism_system.turned.connect(_prism_turned)
  world.prism_system.route_changed.connect(_prism_route_changed)
  world.prism_system.ward_changed.connect(_prism_ward_changed)
 if roof_breached and world.has_method("set_roof_open"):world.set_roof_open(true)
 fx=Effects.new();fx.graphics_profile=campaign.graphics;live.add_child(fx)
 player=Player.new();player.foldframe_unlocked=index==9 and campaign.chapter>=Campaign.FOUNDRY_FIRST;player.set_meta("graphics_preset",campaign.graphics);live.add_child(player)
 player.flight_tier=1+int(campaign.chapter/4)
 player.flight_allowed=_flight_permitted()
 var after_player:=Time.get_ticks_usec()
 player.global_position=Vector3(sector_data.get("spawn",Vector3(0,0.15,32)))
 if index==9 and campaign.mode=="story" and campaign.chapter==Campaign.FOUNDRY_LAST:
  player.global_position=Vector3(-7,.15,-46)
 if player.foldframe!=null:
  if campaign.foundry_decision=="keep_templates":player.foldframe.charge_cost=10.0
  player.foldframe.transition_started.connect(_foldframe_started)
  player.foldframe.transition_committed.connect(_foldframe_committed)
  player.foldframe.transition_rejected.connect(_foldframe_rejected)
 if is_instance_valid(world.inertia_system):world.inertia_system.set_observer(player)
 if index==10 and is_instance_valid(world.orison_system):
  orison_nav_guide=Node3D.new();orison_nav_guide.name="ReceiverNavigation";live.add_child(orison_nav_guide)
  counterpart_visual=CounterpartVisual.new();live.add_child(counterpart_visual)
  counterpart=Counterpart.new();counterpart.bind(player,counterpart_visual,world.orison_system.active_region())
  counterpart_visual.set_reduced_motion(campaign.reduced_motion)
  counterpart.changed.connect(_counterpart_changed);counterpart.rejected.connect(_counterpart_rejected)
  world.orison_system.crossed.connect(_orison_crossed)
  if world.orison_system.has_signal("ward_opened"):world.orison_system.ward_opened.connect(_orison_ward_opened)
 _apply_player_stats(true)
 player.set_perspective(campaign.camera_mode)
 _apply_runtime_preferences()
 _create_ambience(index)
 var after_preferences:=Time.get_ticks_usec()
 if player.lamp:player.lamp.visible=lamp_on
 _sync_deep_blackout()
 player.hurt.connect(_hurt)
 player.hurt_direction.connect(_hurt_direction)
 player.downed.connect(_downed)
 var step_variant:=[0]
 player.footfall.connect(func(_sprinting:bool):
  if not is_instance_valid(fx) or not is_instance_valid(player):return
  var variant:int=step_variant[0]%3
  var played:bool=fx.sound("step_%d_%d"%[index,variant],player.global_position+Vector3.UP*.12)
  _qa_event("footfall",{"sector":index,"variant":variant,"played":played})
  step_variant[0]+=1
 )
 has_loaded=true
 if not preview:_populate_mission(index)
 else:
  # A separate title camera frames the real Saqr model in the environment.
  menu_camera=Camera3D.new();menu_camera.fov=53;menu_camera.near=0.08;menu_camera.far=160;live.add_child(menu_camera)
  menu_camera.global_position=player.global_position+Vector3(-2.4,1.15,-3.2)
  menu_camera.look_at(player.global_position+Vector3(-0.7,1.08,0),Vector3.UP);menu_camera.current=true
 live.process_mode=Node.PROCESS_MODE_DISABLED
 player.active=false
 if qa_telemetry:
  var finish:=Time.get_ticks_usec()
  _qa_event("load_cpu",{"sector":index,"release_ms":(after_release-load_begin)*.001,"world_ms":(after_world-after_release)*.001,"player_ms":(after_player-after_world)*.001,"preferences_ms":(after_preferences-after_player)*.001,"mission_ms":(finish-after_preferences)*.001,"total_ms":(finish-load_begin)*.001,"node_count":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))})

func _actor(asset:String,position_:Vector3)->Node3D:
 var path:=Budget.actor_path(asset,campaign.graphics=="performance")
 if not ResourceLoader.exists(path):return null
 var n:Variant=load(path).instantiate()
 if not n is Node3D:return null
 live.add_child(n);n.global_position=position_;Budget.mark_actor(n,asset,path);Budget.apply_actor(n,campaign.graphics=="performance")
 return n

func _populate_mission(index:int)->void:
 var m:Dictionary=campaign.mission()
 var positions:Array=sector_data.get("objective_positions",[])
 var enemy_positions:Array=sector_data.get("enemy_positions",[])
 if positions.size()<3 or enemy_positions.size()<3:
  push_error("Sector has incomplete gameplay anchors.");return
 # Actual side characters at the start, not just a radio name.
 if index==0 and campaign.chapter==1 and campaign.mode=="story":
  nora=_actor("nora",player.global_position+Vector3(-2.2,0,-2.8))
  if nora:
   nora.look_at(Vector3(player.global_position.x,nora.global_position.y,player.global_position.z),Vector3.UP)
   nora_idle_yaw=nora.rotation.y
   var anims:=nora.find_children("*","AnimationPlayer",true,false)
   if not anims.is_empty() and anims[0].has_animation("Idle"):anims[0].play("Idle")
 if campaign.chapter>=3 or campaign.mode!="story":
  companion=_actor("zez",player.global_position+Vector3(0,2.25,1.4))
  if is_instance_valid(companion):
   companion_brain=CompanionBehavior.new();companion_brain.bind(companion,player)
 if campaign.mode in ["story","expedition"]:
  var echo_id:=str(index)+":signal"
  if not campaign.echoes.has(echo_id):
   var pos:Vector3=sector_data.get("echo_position",positions[3])
   var echo:=_waypoint(pos,"ARCHIVE ECHO","صدى الأرشيف",Color("#b8a0ff"));echo.set_meta("echo_id",echo_id);echo.set_meta("echo_sector",index);bonus_markers.append(echo)
  # Local, tangible discoveries remain optional; no additional main objectives.
  for spec:Dictionary in FieldRecords.available(index,campaign.chapter,campaign.mode=="expedition" and campaign.epilogue_available()):
   if campaign.field_records.has(spec.id):continue
   var point:Vector2=spec.point
   var height:=BasinTerrain.height_at(point) if index==5 else (.15 if index==6 else 0.0)
   var artifact:=FieldRecord.new()
   artifact.set_meta("field_record_id",spec.id);artifact.set_meta("field_sector",index);artifact.set_meta("epilogue",bool(spec.get("epilogue",false)))
   _set_marker_caption(artifact,spec.title,spec.ar)
   live.add_child(artifact);artifact.global_position=Vector3(point.x,height+.035,point.y)
   bonus_markers.append(artifact)
 if campaign.mode in ["challenge","terror"]:
  for i in range(mini(enemy_positions.size(),5)):_spawn_enemy("erased" if campaign.mode=="terror" else ("patrol" if i%2==0 else "beast"),enemy_positions[i])
  return
 if campaign.mode in ["free","afterlight_free","harbor_free","meridian_free","expedition"]:
  if index==10 and campaign.mode=="expedition":return
  if index==6:_prepare_forge_markers(false)
  for i in range(mini(enemy_positions.size(),5)):_spawn_enemy(["patrol","beast","erased"][i%3],enemy_positions[i])
  return
 if m.task=="demolish":
  _prepare_demolition(positions,int(m.goal))
  for i in range(mini(2,enemy_positions.size())):_spawn_enemy("patrol",enemy_positions[i])
 elif m.task=="relay":
  for i in range(int(m.goal)):
   var mode_:String=str(m.get("relay_mode","archive"))
   var en:="RELAY %02d"%(i+1)
   var ar:="مرحّل %02d"%(i+1)
   if mode_=="archive":en="MEMORY %02d"%(i+1);ar="ذاكرة %02d"%(i+1)
   if mode_=="frozen":en="FROZEN · PULSE";ar="متجمد · نبضة"
   if mode_=="resonance":en=RESONANCE[i].en;ar=RESONANCE[i].ar
   var marker:=_waypoint(positions[i],en,ar,Color("#5ee9c8"))
   marker.set_relay_visual(mode_,mode_ in ["frozen","resonance"] or (mode_=="sequence" and i>0),i)
   if mode_=="resonance":marker.set_meta("thread_attuned",false)
   mission_markers.append(marker)
  for i in range(mini(3,enemy_positions.size())):
   _spawn_enemy("erased" if index>=2 else "patrol",enemy_positions[i])
 elif m.task=="forge":
  _prepare_forge_markers(true)
  for i in range(3):_spawn_enemy(["patrol","erased","beast"][i],enemy_positions[i])
 elif m.task=="counterpart":
  for i in Orison.ROOMS.size():
   var marker:=_waypoint(Orison.ROOMS[i].a,"RECEIVER %02d · RECORD"%(i+1),"المستقبل %02d · سجّل"%(i+1),COLORS.counterpart)
   marker.set_meta("counterpart_room",i);marker.beam.hide();mission_markers.append(marker)
 elif m.task=="foldframe":
  foundry_path=FoundryPath.new()
  for i in FoundryDesign.DOCKS.size():
   var row:Dictionary=FoundryDesign.DOCKS[i]
   var marker:=_waypoint(Vector3(float(row.x),.15,float(row.z)+2.6),"DUCT %02d · FOLD"%(i+1),"القناة %02d · اطوِ"%(i+1),COLORS.foldframe)
   marker.set_meta("foundry_duct",i);mission_markers.append(marker)
  for i in range(2):_spawn_enemy(["patrol","erased"][i],enemy_positions[i])
 elif m.task=="anchor":
  for id:String in ["intake","return"]:
   var pos:Vector3=world.inertia_system.stations[id].global_position
   var marker:=_waypoint(pos+Vector3(0,0,-2.0),"INTAKE · ALIGN" if id=="intake" else "RETURN · ALIGN","السحب · محاذاة" if id=="intake" else "العودة · محاذاة",COLORS.inertia)
   marker.set_meta("inertia_station",id);marker.beam.hide();mission_markers.append(marker)
  for i in range(3):_spawn_enemy(["patrol","erased","beast"][i],enemy_positions[i])
 elif m.task=="prism":
  var receiver:=_waypoint(positions[3],"RECEIVER · LINK REQUIRED","المستقبل · يتطلب رابطاً",Color("#e2c7f7"))
  receiver.set_meta("prism_receiver",true);receiver.beam.hide();mission_markers.append(receiver)
  for i in range(3):_spawn_enemy(["patrol","erased","beast"][i],enemy_positions[i])
 elif m.task=="kill":
  for i in range(int(m.goal)):_spawn_enemy("erased",enemy_positions[i%enemy_positions.size()])
 elif m.task=="survive":
  for i in range(mini(4,enemy_positions.size())):_spawn_enemy(["patrol","beast","erased"][i%3],enemy_positions[i])
  wave_timer=7.0
 elif m.task=="boss":
  var boss_pos:Vector3=enemy_positions.back()
  active_boss=_spawn_enemy(String(m.boss),boss_pos)
  if index==6:_prepare_forge_markers(false)
  if active_boss:
   var marker:=_waypoint(boss_pos,"THE FIRST WITNESS" if m.boss=="witness" else "LOCK GUARDIAN","الشاهد الأول" if m.boss=="witness" else "حارس القفل",Color("#ffab50"))
   if m.boss=="tidewarden":_set_marker_caption(marker,"TIDE WARDEN","حارس المد")
   if m.boss=="cartographer":_set_marker_caption(marker,"CARTOGRAPHER","رسام الخرائط")
   if m.boss=="gyrekeeper":_set_marker_caption(marker,"GYRE KEEPER","حارس الدوامة")
   if m.boss=="orisonwarden":
    _set_marker_caption(marker,"THE LISTENER","المستمع")
    active_boss.set_physics_process(false)
    var receiver:=_waypoint(OrisonFinal.CYAN,"RECEIVER · RECORD","المستقبل · سجّل",COLORS.counterpart)
    receiver.set_meta("orison_ward",true);receiver.beam.hide();mission_markers.append(receiver)
   if m.boss=="palimpsest":
    _set_marker_caption(marker,"PALIMPSEST","حارس الطروس")
    for i in FoundryDesign.CONSOLES.size():
     var console:=_waypoint(FoundryDesign.CONSOLES[i],"SERVICE %02d"%(i+1),"صيانة %02d"%(i+1),COLORS.foldframe)
     console.set_meta("foundry_console",i);console.beam.hide();mission_markers.append(console)
   marker.set_meta("boss_marker",true);mission_markers.append(marker)

## Keep semantic caption pairs on the live marker rather than rebuilding the
## world or losing its damage, relay lock, completion or position on language change.
func _set_marker_caption(marker:Node3D,en:String,ar:String)->void:
 marker.set_meta("caption_en",en);marker.set_meta("caption_ar",ar)
 marker.set_caption(local(en,ar))

func _waypoint(pos:Vector3,en:String,ar:String,color:Color)->Node3D:
 var marker=Waypoint.new();marker.target_color=color
 _set_marker_caption(marker,en,ar)
 live.add_child(marker);marker.global_position=pos
 return marker

func _refresh_live_language()->void:
 if is_instance_valid(world):world.set_static_sign_language(campaign.language)
 if is_instance_valid(world) and is_instance_valid(world.prism_system):world.prism_system.set_language(campaign.language)
 if is_instance_valid(world) and is_instance_valid(world.inertia_system):world.inertia_system.set_language(campaign.language)
 var markers:Array=mission_markers.duplicate()
 markers.append_array(bonus_markers)
 for utility in forge_markers.values():
  if not markers.has(utility):markers.append(utility)
 markers.append_array(demolition_markers.values())
 if is_instance_valid(exit_marker):markers.append(exit_marker)
 var observed:=0
 var matching:=0
 var sample:=""
 for marker in markers:
  if not is_instance_valid(marker) or not marker.has_meta("caption_en") or not marker.has_meta("caption_ar"):continue
  var expected:=local(str(marker.get_meta("caption_en")),str(marker.get_meta("caption_ar")))
  marker.set_caption(expected)
  if marker.completed or not is_instance_valid(marker.label) or not marker.label.visible:continue
  observed+=1
  if marker.label.text==expected:matching+=1
  if sample.is_empty():sample=marker.label.text
 if notice_time>0 and notice_texts.size()==2:hp_notice=local(notice_texts[0],notice_texts[1])
 if radio_time>0 and radio_texts.size()==4:
  radio_speaker=local(radio_texts[0],radio_texts[1])
  radio_line=local(radio_texts[2],radio_texts[3])
 _qa_event("localized_live",{"lang":campaign.language,"visible_markers":observed,"matching_markers":matching,"sample":sample,
  "radio_speaker":radio_speaker if radio_time>0 else "","notice":hp_notice if notice_time>0 else ""})

func _prepare_demolition(anchors:Array,count:int)->void:
 var candidates:Array[Node3D]=[]
 for obj in get_tree().get_nodes_in_group("destructible"):
  if obj is Node3D and live.is_ancestor_of(obj) and bool(obj.get_meta("story_support",false)):candidates.append(obj)
 if candidates.size()<count:
  push_error("First chapter requires actual roof supports, not cache substitutes.");return
 var picked:int=0
 for anchor:Vector3 in anchors:
  if picked>=count:break
  var closest:Node3D=null;var d:=INF
  for candidate:Node3D in candidates:
   var x:=anchor.distance_squared_to(candidate.global_position)
   if x<d:closest=candidate;d=x
  if closest:
   candidates.erase(closest);picked+=1
   closest.set_meta("mission_target",true)
   demolition_markers[closest.get_instance_id()]=_waypoint(closest.global_position+Vector3.UP*0.4,"SUPPORT %02d"%picked,"دعامة %02d"%picked,Color("#ffab50"))
 if picked<count:push_error("Insufficient actual destructibles for mission: "+str(picked))

func _spawn_enemy(kind:String,pos:Vector3)->Node3D:
 if not ResourceLoader.exists("res://gameplay/enemy.gd"):return null
 var e:Node3D=load("res://gameplay/enemy.gd").new()
 e.position=live.to_local(pos)
 # Stable authored slot: unrelated resource allocations cannot affect AI.
 var seed_key:int=int(campaign.chapter)*100000+int(world._sector)*1000+enemy_spawn_serial
 enemy_spawn_serial+=1
 e.configure(kind,player,[0.78,1.0,1.23][campaign.difficulty],seed_key)
 e.deep_dark_idle=_deep_blackout_chapter()
 if is_instance_valid(world) and world._sector==8 and is_instance_valid(world.inertia_system):
  var gaps:Array[Vector2]=[]
  for row:Dictionary in world.inertia_system.LAYOUT:gaps.append(Vector2(float(row.far_z),float(row.near_z)))
  e.set_cinder_edge_policy(true,pos,gaps)
  e.cinder_void_resolution.connect(_cinder_enemy_void)
 live.add_child(e);e.global_position=pos
 e.defeated.connect(_enemy_defeated)
 e.footfall.connect(func(family:String,variant:int,at:Vector3,occluded:bool):
  if not is_instance_valid(fx):return
  fx.sound("enemy_step_%s_%d"%[family,variant],at,-6.0 if occluded else 0.0)
 )
 e.attack_warning_started.connect(func(style:String,at:Vector3,source_id:int):
  if is_instance_valid(fx) and state=="play":fx.enemy_warning(style,at,source_id)
 )
 e.attack_warning_ended.connect(func(source_id:int):
  if is_instance_valid(fx):fx.cancel_enemy_warning(source_id)
 )
 return e

func _cinder_enemy_void(enemy:Node3D,resolution:String)->void:
 if not is_instance_valid(enemy):return
 _qa_event("cinder_enemy_void",{"kind":str(enemy.kind),"resolution":resolution,"health":enemy.health})
 if resolution=="boss_recovered":
  if is_instance_valid(fx):fx.pop(enemy.global_position+Vector3.UP,Color("#f2b966"),.9)
  _notice("Gyre guardian recovered · Ward unchanged","عاد حارس الدوامة · الحاجز دون تغيير",2.0)
 elif resolution=="boss_recovery_blocked":
  _notice("Guardian recovery unavailable · Restart checkpoint","تعذرت استعادة الحارس · أعد نقطة الحفظ",4.0)
func _enemy_defeated(enemy:Node3D,reward:int)->void:
 if not is_instance_valid(enemy):return
 fx.loot(enemy.global_position,reward,bool(enemy.is_boss))
 fx.pop(enemy.global_position+Vector3.UP,Color("#ffba79"),0.9)
 fx.sound("impact",enemy.global_position)
 challenge_score+=1
 if campaign.mode=="story":
  if campaign.mission().task=="boss" and enemy==active_boss:
   campaign.record("boss")
   for marker in mission_markers:
    if is_instance_valid(marker) and marker.has_meta("boss_marker"):marker.mark_done()
   active_boss=null
  elif campaign.mission().task=="kill" and String(enemy.kind)=="erased":campaign.record("kill")

func _hurt(_amount:float)->void:
 _screen_shake=0.0 if campaign.reduced_motion else 0.16
 if is_instance_valid(_shield_mesh):_shield_flash=0.20
 _notice("Integrity damaged","تضرر الهيكل",1.0)
 fx.sound("warning",player.global_position)

func _hurt_direction(source:Vector3,shielded:bool)->void:
 if not is_instance_valid(player) or hud==null or state!="play":return
 var direction:Vector3=source-player.global_position
 if Vector2(direction.x,direction.z).length_squared()<.01:return
 var world_bearing:=atan2(-direction.x,-direction.z)
 hud.confirm_incoming(world_bearing,player.yaw,shielded)

func _downed()->void:
 _set_state("downed")
 if hud:
  var name:=local("SPARK LOST","انطفأت الشرارة");var body:=local("Return to the start of this chapter. Your previous checkpoint is safe.","عُد إلى بداية الفصل. نقطة الحفظ السابقة سليمة.")
  if hud.has_method("show_notice"):hud.show_notice(name,body,local("RETRY","أعد المحاولة"),"chapter_begin")
  else:hud.show_chapter(campaign.chapter+1,name,body)

func _notice(en:String,ar:String,duration:float=2.0)->void:
 notice_texts=PackedStringArray([en,ar]);notice_time=duration
 hp_notice=local(en,ar)

func _speak(speaker_en:String,speaker_ar:String,line_en:String,line_ar:String,duration:float=4.5)->void:
 radio_texts=PackedStringArray([speaker_en,speaker_ar,line_en,line_ar])
 # Give the longer translation a reasonable reading interval. No gameplay
 # delay: this is display duration and the timer already pauses with play.
 var reading:=maxf(float(maxi(line_en.length(),line_ar.length()))/17.0+1.0,float(maxi(line_en.split(" ",false).size(),line_ar.split(" ",false).size()))*.30+1.0)
 radio_total=maxf(duration,reading);radio_time=radio_total
 radio_speaker=local(speaker_en,speaker_ar);radio_line=local(line_en,line_ar)
 if fx and player:fx.sound("radio",player.global_position)

func _story_beats()->void:
 if campaign.mode!="story" or radio_time>0:return
 var dialogue:Array=RADIO[campaign.chapter]
 if last_radio_progress<0:
  last_radio_progress=0
  if campaign.chapter==Campaign.AFTERLIGHT_FIRST:
   if campaign.ending=="awaken":_speak("ZEZ","زيز","The sleepers are awake. You can hear their reply now. The basin answered before they spoke.","استيقظ النائمون. يمكنك سماع ردهم. أجاب الحوض قبل أن يتكلموا.",6.0)
   else:_speak("ZEZ","زيز","Quarantine remains. The basin replied to the ledger, not the passengers.","الحجر مستمر. أجاب الحوض السجل لا الركاب.",6.0)
  elif campaign.chapter==Campaign.HARBOR_FIRST:
   if campaign.afterlight_decision=="transmit":_speak("ZEZ","زيز","The ark authenticated your transmission. The harbor is replying to both of us.","صدّقت السفينة إرسالك. يرد المرفأ علينا معاً.",6.0)
   else:_speak("ZEZ","زيز","The sealed record opens an offline repair permit. No signal leaves this harbor yet.","يفتح السجل المحفوظ تصريح إصلاح دون اتصال. لا تغادر إشارة المرفأ بعد.",6.0)
  elif campaign.chapter==Campaign.FOUNDRY_FIRST:
   if campaign.cinder_decision=="cadence":_speak("ZEZ","زيز","The shared cadence powered a maintenance channel the schedule never counted. The foundry is listening.","شغّل الإيقاع المشترك قناة صيانة لم يحسبها الجدول. المسبك يستمع.",6.0)
   else:_speak("ZEZ","زيز","The reserve opened one slow repair route. No crew must cross before they are ready.","فتح الاحتياطي مسار إصلاح بطيئاً. لا يعبر طاقم قبل أن يستعد.",6.0)
  else:_speak(dialogue[0],dialogue[2],dialogue[1],dialogue[3])
 elif campaign.progress>0 and last_radio_progress==0:
  last_radio_progress=campaign.progress
  _speak("ZEZ" if campaign.chapter>=3 else "BLACK BOX","زيز" if campaign.chapter>=3 else "الصندوق الأسود",dialogue[4],dialogue[5])


func _nearest_interaction()->Node3D:
 if not is_instance_valid(player):return null
 var best:Node3D=null;var d:=3.3
 for marker:Node3D in mission_markers:
  if not is_instance_valid(marker) or marker.completed or marker.has_meta("boss_marker"):continue
  var dist:float=player.global_position.distance_to(marker.global_position)
  if dist<d and _field_record_visible(marker):best=marker;d=dist
 if is_instance_valid(exit_marker) and player.global_position.distance_to(exit_marker.global_position)<d and _field_record_visible(exit_marker):
  return exit_marker
 # The service-cell interaction owns its special dock, never a nearby
 # optional echo. Physical clearance and location are still verified.
 if is_instance_valid(best) and best.has_meta("foundry_console") and player.foldframe!=null and player.foldframe.compact():
  var cell:int=int(best.get_meta("foundry_console"))
  var p:Vector3=player.global_position
  if absf(p.x-FoundryDesign.CONSOLES[cell].x)<2.05 and p.z<-47.2 and p.z>-51.5:return best
 for marker in bonus_markers:
  if is_instance_valid(marker) and not marker.completed:
   var dist:float=player.global_position.distance_to(marker.global_position)
   if (marker.has_meta("field_record_id") or (campaign.mode=="expedition" and marker.has_meta("echo_id"))) and dist>2.6:continue
   if dist<d and _field_record_visible(marker):best=marker;d=dist
 if is_instance_valid(nora) and not nora_spoken and player.global_position.distance_to(nora.global_position)<d and _field_record_visible(nora):best=nora
 return best

func _field_record_visible(marker:Node3D)->bool:
 if not is_instance_valid(player) or not is_instance_valid(marker):return false
 var reach_height:=.60 if player.foldframe!=null and player.foldframe.compact() else .86
 var target_height:=1.26 if marker.has_meta("thread_attuned") else .48
 var q:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*reach_height,marker.global_position+Vector3.UP*target_height,1,[player.get_rid()])
 q.collide_with_areas=false
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 return hit.is_empty() or hit.get("collider")==marker or (is_instance_valid(hit.get("collider")) and marker.is_ancestor_of(hit.get("collider")))

## One-time recovery from a replayed sector. Combat loot and shop purchases in
## an expedition stay local to that run; only a verified discovery is merged
## into a separately read story checkpoint, preserving unrelated progress.
func _discover_record(kind:String,id:String,reward:int)->bool:
 if campaign.mode=="story":return campaign.discover_echo(id) if kind=="echo" else campaign.discover_field_record(id)
 if campaign.mode!="expedition" or story_snapshot.is_empty():return false
 var checkpoint=Campaign.new()
 if not checkpoint.load_at() or not checkpoint.expedition_sectors().has(expedition_sector):return false
 for field in ["chapter","ending","afterlight_decision","harbor_decision","meridian_decision","cinder_decision","foundry_decision","orison_decision"]:
  if checkpoint.snapshot().get(field)!=story_snapshot.get(field):
   _notice("Checkpoint changed · return to title","تغير الحفظ · عد للقائمة");return false
 var accepted:bool=false
 if kind=="echo" and id=="%d:signal"%expedition_sector:
  accepted=checkpoint.recover_expedition_echo(expedition_sector)
 elif kind=="field":
  var spec:=FieldRecords.find(id)
  if not spec.is_empty() and int(spec.reward)==reward:accepted=checkpoint.recover_expedition_record(id,expedition_sector)
 if not accepted:return false
 if not checkpoint.save_at():
  _notice("Discovery not saved · try again","لم يحفظ الاكتشاف · حاول مجدداً");return false
 var verified=Campaign.new()
 if not verified.load_at() or verified.snapshot()!=checkpoint.snapshot():
  _notice("Discovery save could not be verified","تعذر التحقق من حفظ الاكتشاف");return false
 story_snapshot=verified.snapshot()
 campaign.field_records=verified.field_records.duplicate()
 campaign.echoes=verified.echoes.duplicate()
 campaign.add_scrap(reward)
 expedition_discoveries+=1;expedition_saved_scrap+=reward
 if hud:hud.set_expedition_context(true,expedition_discoveries,expedition_saved_scrap)
 _qa_event("expedition_record",{"kind":kind,"id":id,"sector":expedition_sector,"reward":reward})
 return true

func _interact()->void:
 var marker:=_nearest_interaction()
 if marker==null:
  _notice("Approach an accessible terminal","اقترب من جهاز خدمة متاح");return
 if marker==exit_marker:
  _advance();return
 if marker==nora:
  nora_spoken=true;_speak("NORA","نورا","That seal carries your serial number. The maintenance archive is yours to read.","يحمل ذلك الختم رقمك التسلسلي. أرشيف الصيانة في انتظارك.",5.5)
  fx.sound("relay",nora.global_position)
  return
 if marker.has_meta("forge_id"):
  var id:=str(marker.get_meta("forge_id"))
  if not world.forge_system.is_ready(id):
   _notice("Aim Lattice Forge at the socket","صوّب نسج الشبكة نحو المقبس");return
  if not bool(marker.get_meta("forge_survey",false)):return
  if campaign.record("forge"):
   marker.mark_done();campaign.add_scrap(8)
   _speak("HARBOR LOG","سجل المرفأ","Crossing verified. The material ledger records a postponed evacuation.","تم التحقق من المعبر. يسجل سجل المواد تأجيل الإجلاء.",5.5)
   fx.sound("relay",marker.global_position);_notice("Crossing verified · +8 scrap","تم التحقق من المعبر · +٨ خردة")
  return
 if marker.has_meta("prism_receiver"):
  if not is_instance_valid(world.prism_system) or not world.prism_system.solved:
   _notice("The route is still disconnected","المسار لا يزال مقطوعاً");return
  if world.prism_system.seal_route() and campaign.record("prism"):
   marker.mark_done();campaign.add_scrap(12)
   _speak("MERIDIAN ARCHIVE","أرشيف الزوال","The timestamp is a proposed future. No order was issued.","الطابع الزمني مستقبل مقترح. لم يصدر أمر.",7.0)
   fx.ring(marker.global_position,2.5,COLORS.prism);fx.sound("relay",marker.global_position)
   _notice("Signal verified · +12 scrap","تم التحقق من الإشارة · +١٢ خردة")
   _qa_event("prism_verified",{"progress":campaign.progress})
  return
 if marker.has_meta("foundry_console"):
  var id:int=int(marker.get_meta("foundry_console"))
  if not is_instance_valid(active_boss) or active_boss.kind!="palimpsest" or foundry_consoles.has(id):return
  var pos:Vector3=player.global_position
  var inside:bool=absf(pos.x-FoundryDesign.CONSOLES[id].x)<2.05 and pos.z<-47.2 and pos.z>-51.5
  if player.foldframe==null or not player.foldframe.compact() or not inside or not player.is_on_floor() or not _target_visible(marker,pos+Vector3.UP*.65,marker.global_position+Vector3.UP*.30):
   _notice("Reach the service cell in compact form","ادخل خلية الصيانة والهيكل مطوي");return
  foundry_consoles[id]=true;marker.mark_done();fx.sound("foldframe_lock",pos)
  if foundry_consoles.size()==FoundryDesign.CONSOLES.size():
   active_boss.set_palimpsest_exposed(true);_notice("Template ward disabled","عُطّل حاجز القالب")
  else:_notice("One service lock released","حُرر أحد أقفال الصيانة")
  _qa_event("foundry_console",{"id":id,"count":foundry_consoles.size(),"ward":active_boss.guarded})
  return
 if marker.has_meta("foundry_duct"):
  _notice("Fold, traverse the duct, then stand","اطوِ الهيكل واعبر القناة ثم قف");return
 if marker.has_meta("inertia_station"):
  _notice("Aim at the station and use Inertia Anchor when aligned","صوّب نحو المحطة واستعمل مرساة القصور عند المحاذاة");return
 if marker.has_meta("field_record_id"):
  var spec:=FieldRecords.resolved(str(marker.get_meta("field_record_id")),campaign.orison_decision)
  if not spec.is_empty() and _discover_record("field",spec.id,int(spec.reward)):
   marker.mark_done()
   if spec.id=="foundry_invalid_form" and is_instance_valid(world):world.set_foundry_cradle_recovered(true)
   _speak(spec.title,spec.ar,spec.body,spec.body_ar,8.0)
   fx.sound("relay",marker.global_position);fx.ring(marker.global_position,.82,Color("#c7b4ff"))
   if bool(spec.get("epilogue",false)):_notice("Afterword recovered · +%d scrap"%int(spec.reward),"استُعيد سجل ما بعد الرد · +%d خردة"%int(spec.reward),2.8)
   else:_notice("Field record recovered · +%d scrap"%int(spec.reward),"استُعيد السجل الميداني · +%d خردة"%int(spec.reward),2.8)
  return
 if marker.has_meta("echo_id"):
  if _discover_record("echo",str(marker.get_meta("echo_id")),7):
   marker.mark_done()
   var memory:Array=ECHOES[int(marker.get_meta("echo_sector"))]
   _speak("ARCHIVE ECHO","صدى الأرشيف",memory[0],memory[1],6.0)
   fx.ring(marker.global_position,2.0,Color("#b8a0ff"));fx.sound("relay",marker.global_position)
   _notice("Memory recovered · +7 scrap","استُعيدت الذاكرة · +٧ خردة")
  return
 if bool(marker.get_meta("relay_locked",false)):
  if str(marker.get_meta("relay_mode"))=="resonance":
   var spec:Dictionary=RESONANCE[int(marker.get_meta("relay_index"))];_notice(spec.hint,spec.hint_ar);return
  if str(marker.get_meta("relay_mode"))=="frozen":_notice("Use COMPRESS to thaw the conduit","استعمل الضغط لإذابة الجليد");return
  _notice("Restore relay %02d first"%(campaign.progress+1),"فعّل المرحّل %02d أولاً"%(campaign.progress+1));return
 if str(marker.get_meta("relay_mode",""))=="resonance" and not bool(marker.get_meta("thread_attuned",false)):
  _notice("Aim at the receiver and use Echo Thread","صوّب نحو المستقبل واستعمل خيط الصدى");return
 marker.mark_done()
 if str(marker.get_meta("relay_mode",""))=="sequence" and campaign.progress+1<mission_markers.size():
  mission_markers[campaign.progress+1].set_relay_visual("sequence",false,campaign.progress+1)
 if str(marker.get_meta("relay_mode",""))=="archive":
  _speak("ZEZ","زيز","Record %02d decrypted. Purge operations trace back to command."%(campaign.progress+1),"فُكّت شفرة السجل %02d. أوامر المحو صادرة من القيادة."%(campaign.progress+1))
 if str(marker.get_meta("relay_mode",""))=="resonance":
  var spec:Dictionary=RESONANCE[int(marker.get_meta("relay_index"))];_speak("WITNESS RECORD","سجل الشاهد",spec.clue,spec.clue_ar,7.0)
 if int(campaign.upgrades.get("repair",0))>0:player.health=minf(player.max_health,player.health+12.0*int(campaign.upgrades.repair))
 fx.ring(marker.global_position,3.0,Color("#5ee9c8"));fx.sound("relay",marker.global_position)
 campaign.record("relay")
 campaign.add_scrap(5)
 _notice("Witness signature recovered · +5 scrap","استُعيدت بصمة الشاهد · +٥ خردة") if str(marker.get_meta("relay_mode",""))=="resonance" else _notice("Relay restored · +5 scrap","تم تشغيل المرحّل · +٥ خردة")

func _on_mission_complete()->void:
 if mission_complete:return
 mission_complete=true
 if campaign.chapter==0 and world.has_method("set_roof_open"):world.set_roof_open(true,true)
 var points:Array=sector_data.get("objective_positions",[])
 var pos:Vector3=points.back() if not points.is_empty() else player.global_position+Vector3(0,0,-6)
 exit_marker=_waypoint(pos,"EXTRACTION","بوابة العبور",Color("#c6f38e"))
 fx.sound("relay",player.global_position)
 _notice("Objective complete. Reach extraction.","اكتمل الهدف. بلغ بوابة العبور.",4.0)

func _show_checkpoint_write_error(body:String="")->void:
 checkpoint_error_origin=state
 _set_state("checkpoint_error")
 if hud:
  if body.is_empty():body=local("This change was not saved. Check available storage, then return and try again.","لم يُحفظ هذا التغيير. تحقق من المساحة المتاحة ثم عد وحاول مجدداً.")
  hud.show_notice(local("CHECKPOINT NOT SAVED","لم يُحفظ التقدم"),body,local("RETURN","عودة"),"checkpoint_back")

func _show_checkpoint_read_error()->void:
 unreadable_checkpoint=true
 _set_state("checkpoint_read_error")
 if hud:
  hud.show_notice(local("CHECKPOINT UNAVAILABLE","تعذر فتح نقطة الحفظ"),local("No verified checkpoint could be read. Existing save files have not been changed. Return to the title and try again.","تعذر قراءة نقطة حفظ موثوقة. لم تتغير ملفات الحفظ الموجودة. عد إلى القائمة وحاول مجدداً."),local("RETURN TO TITLE","العودة للقائمة"),"checkpoint_read_back")
 _qa_event("checkpoint_read_error",{})

func _commit_story_transition(kind:String,value:String="")->bool:
 var result:String=campaign.commit_story_step(kind,value,"" if developer_story!=null else Campaign.SAVE)
 if developer_story!=null and result==Campaign.STORY_COMMITTED:developer_checkpoint=campaign.snapshot()
 if result==Campaign.STORY_COMMITTED:return true
 if result==Campaign.STORY_STORAGE_ERROR:
  _show_checkpoint_write_error()
  _qa_event("checkpoint_storage_error",{"action":kind})
 return false

func _show_story_choice()->bool:
 if campaign.chapter==Campaign.ORISON_LAST:
  end_pending=true;_set_state("orison_ending")
  if hud:hud.show_orison_choice(local("The reply can be heard by the crew now or held in a protected interval. Choose who hears it first.","يمكن للطاقم سماع الرد الآن أو حفظه لفترة محمية. اختر من يسمعه أولاً."))
  return true
 if campaign.chapter==Campaign.FOUNDRY_LAST:
  end_pending=true;_set_state("foundry_ending")
  if hud:hud.show_foundry_choice(local("The foundry can repair a person without erasing their form. Share the blueprints, or preserve the original templates for careful recovery.","يمكن للمسبك إصلاح شخص دون محو شكله. شارك المخططات أو احفظ القوالب الأصلية لاستعادة متأنية."))
  return true
 if campaign.chapter==Campaign.CINDER_LAST:
  end_pending=true;_set_state("cinder_ending")
  if hud:hud.show_cinder_choice(local("The engine's schedule can finally include those who wait. Share the short holds across every crew, or retain a reserve so a crossing can remain safe for longer.","يمكن لجدول المحرك أخيراً أن يشمل المنتظرين. وزّع التثبيت القصير بين جميع الأطقم، أو احتفظ باحتياطي يطيل زمن العبور الآمن."))
  return true
 if campaign.chapter==Campaign.MERIDIAN_LAST:
  end_pending=true;_set_state("meridian_ending")
  if hud:hud.show_meridian_choice(local("The archive contains drafts, not commands. Publish the maps so future crews can choose their own routes, or leave a quiet corridor outside the old registry.","يحتوي الأرشيف على مسودات لا أوامر. انشر الخرائط ليختار القادمون مساراتهم، أو اترك ممراً هادئاً خارج السجل القديم."))
  return true
 if campaign.chapter==Campaign.HARBOR_LAST:
  end_pending=true;_set_state("harbor_ending")
  if hud:hud.show_harbor_choice(local("The ledger confirms the harbor deferred evacuation to power the tide gate. Share repair blueprints with Asterion, or reserve the material for the people still here.","يؤكد السجل تأجيل إجلاء المرفأ لإبقاء بوابة المد قيد التشغيل. شارك مخططات الإصلاح مع أستيريون أو احتفظ بالمواد لمن لا يزالون هنا."))
  return true
 if campaign.chapter==Campaign.AFTERLIGHT_LAST:
  end_pending=true;_set_state("archive_ending")
  if hud:hud.show_archive_choice(local("The witness record predates the ark. Transmit the full record to the sleepers and risk an uncertain response, or seal it locally so the evidence survives without changing the ark's decision.","يسبق سجل الشاهد السفينة. بث السجل كاملاً للنائمين مع احتمال رد مجهول، أو احفظه محلياً ليبقى الدليل دون تغيير قرار السفينة."))
  return true
 if campaign.chapter==Campaign.BASE_LAST_CHAPTER:
  end_pending=true;_set_state("ending")
  if hud:hud.show_ending(local("The command seal is broken. Awaken ten thousand sleepers and risk contact with the unknown signal, or maintain quarantine and broadcast the evidence for a future crew to decide.","انكسر ختم القيادة. أيقظ عشرة آلاف نائم وخاطر بالاتصال بالإشارة المجهولة، أو حافظ على الحجر وابث الأدلة ليقرر طاقم مستقبلي."))
  return true
 return false

func _show_settings_write_error()->void:
 if hud:settings_error_view={"origin":hud._settings_origin,"page":hud._settings_page}
 _set_state("settings_error")
 if hud:hud.show_notice(local("SETTING NOT SAVED","لم يُحفظ الإعداد"),local("This setting has not changed. Check available storage, then try again.","لم يتغير هذا الإعداد. تحقق من المساحة المتاحة ثم حاول مجدداً."),local("RETURN","عودة"),"settings_error_back")

func _change_preference(name:String,value:Variant)->void:
 if name=="touch_layout" and state!="settings":return
 var requested:Variant=value
 if name=="camera" and value==null:requested="fpp" if campaign.camera_mode=="tpp" else "tpp"
 var result:String=campaign.commit_setting(name,requested)
 if result==Campaign.SETTING_INVALID:return
 if result==Campaign.SETTING_STORAGE_ERROR:
  if name=="camera" and state=="play":
   campaign.use_session_camera(str(requested))
   _apply_camera_preference()
   _notice("Camera changed for this session · setting not saved","تغير المنظور لهذه الجلسة · لم يُحفظ الإعداد",4.0)
  elif state=="settings":_show_settings_write_error()
  else:_notice("Setting not saved · try again","لم يُحفظ الإعداد · حاول مجدداً",4.0)
  return
 if result==Campaign.SETTING_UNCHANGED:
  if name=="camera" and is_instance_valid(player) and player.camera_mode!=campaign.camera_mode:_apply_camera_preference()
  if hud:hud.set_runtime_preferences(campaign.ui_preferences())
  return
 match name:
  "language":_refresh_live_language()
  "camera":_apply_camera_preference()
  "graphics":_apply_runtime_preferences()
  "sensitivity":_apply_sensitivity_preference()
  "volume","sfx_volume","ambience_volume","cue_volume":_apply_audio_preferences()
  "reduced_motion","reticle":_apply_comfort_preferences()
  "anchor_assist":_cancel_inertia(false);_apply_comfort_preferences()
 if hud:hud.set_runtime_preferences(campaign.ui_preferences())

func _apply_camera_preference()->void:
 if is_instance_valid(player):player.set_perspective(campaign.camera_mode)
 if hud:hud.set_camera(campaign.camera_mode)

func _apply_sensitivity_preference()->void:
 if is_instance_valid(player):
  player.look_multiplier={"low":0.70,"normal":1.0,"high":1.4}.get(campaign.sensitivity,1.0)

func _settings_error_back()->void:
 if state!="settings_error":return
 _set_state("settings")
 if hud:hud.restore_settings_view(str(settings_error_view.get("origin","menu")),str(settings_error_view.get("page","display")))
 settings_error_view.clear()

func _checkpoint_back()->void:
 if state!="checkpoint_error":return
 var origin:=checkpoint_error_origin;checkpoint_error_origin=""
 if origin=="play":
  _set_state("play")
  if hud:hud.show_game()
  _notice("Checkpoint not saved · retry extraction","لم يُحفظ التقدم · أعد محاولة العبور",4.0)
 elif origin=="ending_done":
  match campaign.chapter:
   Campaign.BASE_LAST_CHAPTER:_show_afterlight_offer()
   Campaign.AFTERLIGHT_LAST:_show_archive_outcome()
   Campaign.HARBOR_LAST:_show_harbor_outcome()
   Campaign.MERIDIAN_LAST:_show_meridian_outcome()
   Campaign.CINDER_LAST:_show_cinder_outcome()
   Campaign.FOUNDRY_LAST:_show_foundry_outcome()
   Campaign.ORISON_LAST:_show_orison_outcome()
   _:_menu()
 elif origin in ["ending","archive_ending","harbor_ending","meridian_ending","cinder_ending","foundry_ending","orison_ending"]:
  if not _show_story_choice():_menu()
 else:_menu()

func _advance()->void:
 if not campaign.ready_to_advance() or state!="play":return
 if _show_story_choice():return
 if _commit_story_transition("advance"):_start_chapter()

func _start_chapter(with_intro:bool=false)->void:
 if state=="loading":return
 _set_state("loading")
 expedition_discoveries=0;expedition_saved_scrap=0
 if hud:hud.set_expedition_context(false)
 var target_index:int=int(campaign.mission().sector)
 if hud:hud.show_loading(target_index)
 # Present a real loading panel before expensive resource and shader work.
 if DisplayServer.get_name()!="headless":
  await get_tree().process_frame
  await RenderingServer.frame_post_draw
  await get_tree().create_timer(0.18).timeout
  await RenderingServer.frame_post_draw
 var load_begin:=Time.get_ticks_msec()
 _load_sector(target_index)
 if hud:hud.mark_loading_built()
 _qa_event("sector_cpu_ready",{"duration_ms":Time.get_ticks_msec()-load_begin})
 if DisplayServer.get_name()!="headless":
  await get_tree().process_frame
  await RenderingServer.frame_post_draw
 _qa_event("sector_first_render_return",{"duration_ms":Time.get_ticks_msec()-load_begin})
 await _warm_runtime_vfx()
 if with_intro and campaign.chapter in [0,Campaign.AFTERLIGHT_FIRST,Campaign.HARBOR_FIRST,Campaign.MERIDIAN_FIRST,Campaign.CINDER_FIRST,Campaign.FOUNDRY_FIRST,Campaign.ORISON_FIRST] and hud and hud.has_method("show_cinematic"):
  _start_cinematic("orison_arrival" if campaign.chapter==Campaign.ORISON_FIRST else ("opening" if campaign.chapter==0 else ("afterlight_arrival" if campaign.chapter==Campaign.AFTERLIGHT_FIRST else ("harbor_arrival" if campaign.chapter==Campaign.HARBOR_FIRST else ("meridian_arrival" if campaign.chapter==Campaign.MERIDIAN_FIRST else ("cinder_arrival" if campaign.chapter==Campaign.CINDER_FIRST else "foundry_arrival"))))))
  return
 _show_briefing()

func _warm_runtime_vfx()->void:
 if not vfx_warmup.should_prepare(campaign.graphics):return
 if hud:hud.mark_loading_warming()
 _qa_event("vfx_warm_begin",{"profile":campaign.graphics})
 await get_tree().process_frame
 var report:Dictionary=await vfx_warmup.prepare(self,campaign.graphics,player.camera)
 _qa_event("vfx_warm_end",report)
func _show_briefing()->void:
 _set_state("chapter")
 if hud:
  var d:Dictionary=campaign.mission()
  var tip:Array=Campaign.FIRST_TOUCH_TIP if campaign.chapter==0 and touch_enabled else (Campaign.FIRST_DESKTOP_TIP if campaign.chapter==0 else Campaign.FIELD_TIPS[campaign.chapter])
  var tip_text:=local(tip[0],tip[1])
  var new_power:Dictionary={2:["MODULE ACQUIRED: COMPRESS","وحدة مكتسبة: الضغط"],4:["MODULE ACQUIRED: DEFLECT","وحدة مكتسبة: العزل"],7:["MODULE ACQUIRED: JAM","وحدة مكتسبة: التعطيل"],8:["MODULE ACQUIRED: PLASMA","وحدة مكتسبة: البلازما"],10:["MODULE ACQUIRED: ECHO THREAD","وحدة مكتسبة: خيط الصدى"]}
  if DeepBlackout.applies(int(d.sector),campaign.chapter,campaign.mode):
   tip_text=local("Optical blackout · Activate LAMP to reveal the pressure tunnel. Listen for enemy warnings.","انطفاء بصري · فعّل المصباح لكشف الممر. استمع لتحذيرات الخصوم.")+"\n"+tip_text
  if new_power.has(campaign.chapter):
   var msg:Array=new_power[campaign.chapter]
   tip_text=local(msg[0],msg[1])+" · "+local("Switch with MODULE / R","بدّل بزر الوحدة")+"\n"+tip_text
  hud.show_chapter(campaign.chapter+1,campaign.localized(d,"title","ar"),campaign.localized(d,"body","body_ar"),tip_text)

func _start_challenge(mode_:String,selected_sector:=-1)->void:
 if developer_story!=null:return
 if mode_=="expedition":
  if selected_sector<0:selected_sector=expedition_sector
  if not campaign.expedition_sectors().has(selected_sector):return
  expedition_sector=selected_sector
 if state=="loading" or (mode_=="afterlight_free" and campaign.afterlight_decision.is_empty()) or (mode_=="harbor_free" and campaign.harbor_decision.is_empty()) or (mode_=="meridian_free" and campaign.meridian_decision.is_empty()):return
 _set_state("loading")
 var target_index:int=expedition_sector if mode_=="expedition" else (7 if mode_=="meridian_free" else (6 if mode_=="harbor_free" else (5 if mode_=="afterlight_free" else (3 if mode_=="terror" else (0 if mode_=="challenge" else 1)))))
 if hud:hud.show_loading(target_index)
 if DisplayServer.get_name()!="headless":
  await get_tree().process_frame
  await RenderingServer.frame_post_draw
 if campaign.mode=="story":story_snapshot=campaign.snapshot()
 campaign.mode=mode_
 expedition_discoveries=0;expedition_saved_scrap=0
 if hud:hud.set_expedition_context(mode_=="expedition")
 challenge_duration=90.0 if mode_=="terror" else 75.0
 _load_sector(target_index)
 if hud:hud.mark_loading_built()
 if DisplayServer.get_name()!="headless":
  await get_tree().process_frame
  await RenderingServer.frame_post_draw
 await _warm_runtime_vfx()
 if mode_=="expedition":
  # A disabled SpringArm has not yet positioned its camera child. Start
  # the handoff at its authored arm distance, not at the player's head.
  # Every current expedition spawn's swept camera corridor is verified
  # against the native colliders after simulation resumes.
  player.camera.position.z=player.spring.spring_length
  _start_cinematic("expedition_arrival");return
 _set_state("play")
 if hud:hud.show_game()
 _notice("%d seconds · Survive and collect scrap"%int(challenge_duration) if mode_ in ["challenge","terror"] else "Free exploration","%d ثانية · اجمع الخردة واصمد"%int(challenge_duration) if mode_ in ["challenge","terror"] else "استكشاف حر",4.0)

## End a temporary run by preferring the current verified checkpoint, not a
## possibly stale in-memory copy. A fresh free run has no saved story; only
## that case may return to the original fresh state without disk data.
func _restore_story()->bool:
 if developer_story!=null:
  campaign=developer_story
  developer_story=null;developer_checkpoint.clear()
  campaign.load_settings()
  return true
 if campaign.mode=="story":return true
 var expected:=bool(story_snapshot.get("has_checkpoint",false)) or campaign.checkpoint_artifacts_present()
 var loaded:=campaign.load_at()
 if not loaded and not story_snapshot.is_empty():campaign.restore(story_snapshot)
 story_snapshot.clear()
 campaign.load_settings()
 campaign.mode="story"
 expedition_sector=-1
 expedition_discoveries=0;expedition_saved_scrap=0
 if hud:hud.set_expedition_context(false)
 if loaded:
  unreadable_checkpoint=false
  return true
 if expected:
  campaign.has_checkpoint=false
  unreadable_checkpoint=true
  return false
 return true

func _start_developer_stage(index:int)->void:
 if state!="menu" or index<0 or index>=Campaign.CHAPTERS.size():return
 if developer_story!=null:return
 var staged=Campaign.new()
 var data:Dictionary=campaign.snapshot()
 data.merge({"chapter":index,"scrap":0,"upgrades":{},"echoes":{},"field_records":{},"ending":"awaken" if index>=Campaign.AFTERLIGHT_FIRST else "","afterlight_decision":"transmit" if index>=Campaign.HARBOR_FIRST else "","harbor_decision":"blueprints" if index>=Campaign.MERIDIAN_FIRST else "","meridian_decision":"broadcast" if index>=Campaign.CINDER_FIRST else "","cinder_decision":"cadence" if index>=Campaign.FOUNDRY_FIRST else "","foundry_decision":"share_forms" if index>=Campaign.ORISON_FIRST else "","orison_decision":"","has_checkpoint":true},true)
 if not staged.restore(data):return
 developer_story=campaign;campaign=staged;developer_checkpoint=campaign.snapshot()
 _start_chapter()

func _action(name:String,value:Variant=null)->void:
 if state=="loading":return
 if state=="checkpoint_error" and name!="checkpoint_back":return
 if state=="checkpoint_read_error" and name!="checkpoint_read_back":return
 if state=="settings_error" and name!="settings_error_back":return
 _qa_event("action",{"action":name,"value":value})
 match name:
  "developer_stage":
   if value is int:_start_developer_stage(value)
  "new_game":
   if unreadable_checkpoint and not campaign.preserve_unreadable_checkpoint():
    _show_checkpoint_write_error(local("The old checkpoint could not be preserved. No new story was started. Check available storage and try again.","تعذر حفظ نسخة من نقطة الحفظ القديمة. لم تبدأ قصة جديدة. تحقق من المساحة المتاحة ثم حاول مجدداً."));return
   if _commit_story_transition("restart"):
    unreadable_checkpoint=false;story_snapshot.clear();expedition_sector=-1;expedition_return="challenge";_start_chapter(true)
  "checkpoint_back":_checkpoint_back()
  "checkpoint_read_back":_menu()
  "continue":
   if campaign.has_checkpoint or unreadable_checkpoint:
    if not campaign.load_at():_show_checkpoint_read_error();return
    unreadable_checkpoint=false;campaign.load_settings()
    if campaign.chapter>=Campaign.ORISON_FIRST:
     if campaign.orison_decision.is_empty():_start_chapter()
     else:_show_orison_outcome()
    elif campaign.chapter>=Campaign.FOUNDRY_FIRST:
     if campaign.foundry_decision.is_empty():_start_chapter()
     else:_show_foundry_outcome()
    elif campaign.chapter>=Campaign.CINDER_FIRST:
     if campaign.cinder_decision.is_empty():_start_chapter()
     else:_show_cinder_outcome()
    elif campaign.chapter>=Campaign.MERIDIAN_FIRST:
     if campaign.meridian_decision.is_empty():_start_chapter()
     else:_show_meridian_outcome()
    elif campaign.ending.is_empty() or (campaign.chapter>=Campaign.AFTERLIGHT_FIRST and campaign.afterlight_decision.is_empty()) or (campaign.chapter>=Campaign.HARBOR_FIRST and campaign.harbor_decision.is_empty()):_start_chapter()
    elif campaign.afterlight_decision.is_empty():_show_afterlight_offer()
    elif campaign.harbor_decision.is_empty():_show_archive_outcome()
    else:_show_harbor_outcome()
  "chapter_begin":
   if state=="downed":
    if campaign.mode=="story":
     if developer_story!=null:
      campaign.restore(developer_checkpoint);campaign.load_settings();_start_chapter();return
     if not campaign.load_at():_show_checkpoint_read_error();return
     unreadable_checkpoint=false;campaign.load_settings();_start_chapter()
    else:_start_challenge(campaign.mode)
   elif state in ["ending_done","challenge_done"]:
    if _restore_story():_menu()
    else:_show_checkpoint_read_error()
   elif state=="chapter":
    _set_state("play")
    if hud:hud.show_game()
  "archive":
   if state=="pause":
    _set_state("archive");if hud:hud.show_archive(campaign.archive_entries(ECHOES))
  "archive_back":
   if state=="archive":_set_state("pause");if hud:hud.show_pause()
  "pause":
   if state=="play":
    _set_state("pause");if hud:hud.show_pause()
  "resume":
   if state in ["pause","shop"]:
    _set_state("play");if hud:hud.show_game()
  "menu":
   if _restore_story():_menu()
   else:_show_checkpoint_read_error()
  "settings":
   return_state=state
   _set_state("settings");if hud:hud.show_settings()
  "settings_back","back":
   if return_state=="pause":
    _set_state("pause")
    if hud:hud.show_pause()
   else:
    _menu()
  "language","difficulty","camera","graphics","sensitivity","volume","sfx_volume","ambience_volume","cue_volume","haptics","reduced_motion","anchor_assist","reticle","touch_layout":
   _change_preference(name,value)
  "settings_error_back":_settings_error_back()
  "synthesis":
   if state=="ending_done" and campaign.epilogue_complete():
    var record:=campaign.synthesis_record()
    if not record.is_empty():
     _set_state("synthesis")
     if hud:hud.show_synthesis(record)
  "synthesis_back":
   if state=="synthesis":_show_orison_outcome()
  "synthesis_trace":
   if state=="synthesis" and campaign.epilogue_complete():
    _set_state("synthesis_trace")
    if hud:hud.show_synthesis_trace()
  "synthesis_trace_step":
   if state=="synthesis_trace" and value is int and hud:hud.advance_synthesis_trace(value)
  "synthesis_trace_back":
   if state=="synthesis_trace":
    _set_state("synthesis")
    if hud:hud.return_synthesis()
  "expeditions_menu":
   if developer_story==null and state in ["menu","ending_done"] and not campaign.expedition_sectors().is_empty():
    expedition_return=str(hud.screen) if hud else "challenge"
    _set_state("expeditions")
    if hud:hud.show_expeditions(campaign.expedition_sectors(),campaign.expedition_stats())
  "expeditions_back":
   if state=="expeditions":
    if expedition_return=="orison_review":_show_orison_outcome()
    elif expedition_return=="foundry_review":_show_foundry_outcome()
    elif expedition_return=="cinder_review":_show_cinder_outcome()
    elif expedition_return=="meridian_review":_show_meridian_outcome()
    elif expedition_return=="harbor_review":_show_harbor_outcome()
    elif expedition_return=="archive_review":_show_archive_outcome()
    else:
     _set_state("menu")
     if hud:
      if expedition_return=="developer_stages":hud._dispatch("developer_menu",null)
      else:hud.show_menu(campaign.has_checkpoint)
  "expedition_begin":
   if state=="expeditions" and value is int and campaign.expedition_sectors().has(int(value)):
    _start_challenge("expedition",int(value))
  "challenge":_start_challenge(str(value) if str(value) in ["free","terror"] else "challenge")
  "free_play","free":_start_challenge("free")
  "shop":
   if state in ["play","pause"]:
    _set_state("shop");if hud:hud.show_shop(campaign.shop_items(),campaign.scrap)
  "buy":
   if state=="shop":
    if campaign.buy(str(value)):
     _apply_player_stats(false)
     _notice("Upgrade fitted","تم تركيب الترقية")
    if hud:hud.show_shop(campaign.shop_items(),campaign.scrap)
  "afterlight_begin":
   if state=="ending_done" and _commit_story_transition("afterlight_begin"):
    _start_chapter(true)
  "afterlight_explore":
   if state=="ending_done" and not campaign.afterlight_decision.is_empty():_start_challenge("afterlight_free")
  "harbor_begin":
   if state=="ending_done" and _commit_story_transition("harbor_begin"):_start_chapter(true)
  "harbor_explore":
   if state=="ending_done" and not campaign.harbor_decision.is_empty():_start_challenge("harbor_free")
  "meridian_begin":
   if state=="ending_done" and _commit_story_transition("meridian_begin"):_start_chapter(true)
  "orison_decision":
   if state=="orison_ending" and end_pending and _commit_story_transition("orison_decision",str(value)):
    end_pending=false
    if is_instance_valid(live) and is_instance_valid(player):_start_cinematic("orison_reply")
    else:_show_orison_outcome()
  "orison_begin":
   if state=="ending_done" and _commit_story_transition("orison_begin"):_start_chapter(true)
  "foundry_begin":
   if state=="ending_done" and _commit_story_transition("foundry_begin"):_start_chapter(true)
  "foundry_decision":
   if state=="foundry_ending" and end_pending and _commit_story_transition("foundry_decision",str(value)):
    end_pending=false;_show_foundry_outcome()
  "cinder_begin":
   if state=="ending_done" and _commit_story_transition("cinder_begin"):_start_chapter(true)
  "cinder_decision":
   if state=="cinder_ending" and end_pending and _commit_story_transition("cinder_decision",str(value)):
    end_pending=false;_show_cinder_outcome()
  "meridian_explore":
   if state=="ending_done" and not campaign.meridian_decision.is_empty():_start_challenge("meridian_free")
  "meridian_decision":
   if state=="meridian_ending" and end_pending and _commit_story_transition("meridian_decision",str(value)):
    end_pending=false;_show_meridian_outcome()
  "harbor_decision":
   if state=="harbor_ending" and end_pending and _commit_story_transition("harbor_decision",str(value)):
    end_pending=false;_show_harbor_outcome()
  "archive_decision":
   if state=="archive_ending" and end_pending and _commit_story_transition("archive_decision",str(value)):
    end_pending=false;_show_archive_outcome()
  "ending":
   if state=="ending" and end_pending and _commit_story_transition("ending",str(value)):
    end_pending=false
    _start_cinematic("finale")
  "cinematic_skip":
   if state=="cinematic":_finish_cinematic()
  "quit":get_tree().quit()
  "power_next":
   if state=="play" and power_switch_left<=0 and not _foldframe_busy():
    var next:=PowerCatalog.next_power(selected_power,campaign.chapter,not campaign.orison_decision.is_empty())
    if next!=selected_power:
     selected_power=next;attack_hold=false;power_switch_left=.48
     _cancel_thread(false);player.begin_module_switch(next);fx.sound("module_shift",player.global_position+Vector3.UP)
     _refresh_hud()
  "flight":
   if state=="play" and not _foldframe_busy():
    if player.flight_left>0:player.stop_flight()
    elif player.begin_flight():fx.signal_wave(player.global_position,1.8,Color("#ffb96c"),"pulse",.35);fx.sound("pulse",player.global_position)
    else:_notice("Grounded launch only · safe terrain required","إقلاع من أرض آمنة فقط",1.2)
  "attack_hold":
   if state=="play":
    attack_hold=bool(value) and not _foldframe_busy() and selected_power=="arc" and power_switch_left<=0
    if bool(value) and power_switch_left<=0 and not _foldframe_busy():_ability(selected_power)
  "attack","arc","pulse","magnet","shield","slow","meteor","plasma","thread","forge","prism","inertia","foldframe","counterpart":
   if state=="play":_ability(selected_power if name=="attack" else name)
  "interact":
   if state=="play":_interact()
  "lamp":
   if state=="play" and lamp_available and player:
    lamp_on=not lamp_on;player.lamp.visible=lamp_on;_sync_deep_blackout();fx.sound("relay",player.global_position)
    _notice("Signal lamp active" if lamp_on else "Signal lamp off","مصباح الإشارة يعمل" if lamp_on else "مصباح الإشارة مطفأ")
    _refresh_hud()
  "sprint":
   if player and state=="play" and sprint_left<=0 and not _foldframe_busy() and player.pay_energy(7.0):
    sprint_left=1.4;player.touch_sprint=true;fx.ring(player.global_position,1.8,COLORS.magnet,0.30)
 

func _show_afterlight_offer()->void:
 end_pending=false;_set_state("ending_done")
 if hud:
  var body:=local("The passengers awaken. A reply arrives: WE REMEMBER YOU.","يستيقظ الركاب. يصل رد: نحن نتذكرك.") if campaign.ending=="awaken" else local("Containment remains. A reply arrives: SEED 12 RECEIVED.","يبقى الحجر. يصل رد: تم استلام البذرة ١٢.")
  hud.show_episode_offer(body+local(" Asterion has detected a signal beneath the hull. Follow it to Echolight Basin."," رصدت أستيريون إشارة أسفل الهيكل. اتبعها إلى حوض صدى الضوء."))

func _show_archive_outcome()->void:
 _set_state("ending_done")
 if hud:
  var body:=local("The record travels through the ark. A new reply contains coordinates beyond the basin: a witness older than memory.","يعبر السجل السفينة. يحوي الرد الجديد إحداثيات وراء الحوض: شاهد أقدم من الذاكرة.") if campaign.afterlight_decision=="transmit" else local("The record remains intact in the sanctuary. Zez discovers coordinates hidden in its oldest layer: a witness beyond the basin.","يبقى السجل سليماً في المزار. يكتشف زيز إحداثيات مخفية في طبقته الأقدم: شاهد وراء الحوض.")
  var reward:=local(" Reward: Signal Capacitor · +10% charge regeneration."," المكافأة: مكثف الإشارة · زيادة تجدد الشحنة ١٠٪.") if campaign.afterlight_decision=="transmit" else local(" Reward: Archive Aegis · +1.25 seconds of shield duration."," المكافأة: درع الأرشيف · زيادة مدة الدرع ١٫٢٥ ثانية.")
  hud.show_archive_review(body+reward,true)

func _show_harbor_outcome()->void:
 _set_state("ending_done")
 if hud:
  var body:=local("The ark receives a repair method rather than another order. Reward: Blueprint Matrix · Forge charge cost reduced by 4.","تتلقى السفينة طريقة إصلاح لا أمراً آخر. المكافأة: مصفوفة المخطط · تخفيض تكلفة النسج ٤ شحنات.") if campaign.harbor_decision=="blueprints" else local("The harbor reserves its materials for a new evacuation. Reward: Tide Armor · +15 maximum integrity.","يحتفظ المرفأ بمواده لإجلاء جديد. المكافأة: درع المد · زيادة السلامة القصوى ١٥ نقطة.")
  hud.show_harbor_review(body+local(" A new signal points to the Meridian archive."," تحمل إشارة جديدة إحداثيات أرشيف الزوال."))

func _show_meridian_outcome()->void:
 _set_state("ending_done")
 if hud:
  var body:=local("The drafts are no longer commands. Horizon Lens: Prism Link costs 5 charge.","لم تعد المسودات أوامر. عدسة الأفق: تكلفة رابط المنشور ٥ شحنات.") if campaign.meridian_decision=="broadcast" else local("One corridor remains outside the registry. Quiet Corridor: 0.50s of post-hit grace.","يبقى ممر خارج السجل. الممر الهادئ: حماية نصف ثانية بعد الإصابة.")
  hud.show_meridian_review(body+local(" The maps reveal the hidden Cinder Gyre."," تكشف الخرائط دوامة الجمر المخفية."))

func _show_orison_outcome()->void:
 _set_state("ending_done")
 if hud:
  var body:=local("The crew receives the reply together.","يتلقى الطاقم الرد معاً.") if campaign.orison_decision=="all_voices" else local("The reply is preserved during a quiet listening interval.","حُفظ الرد خلال فترة استماع هادئة.")
  if campaign.epilogue_available():
   var count:=FieldRecords.RECORDS.filter(func(row):return bool(row.get("epilogue",false)) and not campaign.field_records.has(row.id)).size()
   if count>0:body+=local(" %d afterwords remain across the eleven worlds."%count," تبقت %d سجلات لما بعد الرد عبر العوالم الإحدى عشرة.")
   else:body+=local(" Every afterword has been recovered. The Empty Signature is ready."," استُعيدت جميع سجلات ما بعد الرد. اكتمل التوقيع الفارغ.")
  hud.show_orison_review(body,campaign.epilogue_complete())
func _show_foundry_outcome()->void:
 _set_state("ending_done")
 if hud:
  var text_:=local("The crew shares repair blueprints. +35 salvage has been awarded.","شارك الطاقم مخططات الإصلاح. مُنحت ٣٥ خردة.") if campaign.foundry_decision=="share_forms" else local("The recovered templates are preserved. Foldframe now costs 2 fewer charge.","حُفظت القوالب المستعادة. يكلف طي الهيكل شحنتين أقل.")
  hud.show_foundry_review(text_)

func _counterpart_available()->bool:
 if counterpart==null or not is_instance_valid(world) or not is_instance_valid(world.orison_system):return false
 if world.orison_system.has_signal("ward_opened"):return not bool(world.orison_system.ward_released)
 return world.orison_system.crossed_count<Orison.ROOMS.size()
func _orison_ward_opened()->void:
 if not is_instance_valid(active_boss) or active_boss.kind!="orisonwarden":return
 active_boss.set_orison_exposed(true);active_boss.set_physics_process(true)
 for marker in mission_markers:
  if is_instance_valid(marker) and marker.has_meta("orison_ward"):marker.mark_done()
 _notice("Listening ward open · face the Listener","انفتح حاجز الاستماع · واجه المستمع",3.0)
 _qa_event("orison_ward_open",{"guarded":active_boss.guarded})
func _counterpart_changed(value:String)->void:
 if value=="recording":_notice("Recording · reach cyan and wait","التسجيل جارٍ · بلغ الفيروزي وانتظر",2.2)
 elif value=="ready":_notice("Trace ready · REPLAY (18 charge)","الأثر جاهز · أعده (١٨ شحنة)",2.5)
 elif value=="playing":_notice("Trace playing · reach ivory receiver","الأثر يعمل · بلغ المستقبل العاجي",2.0)
 _qa_event("counterpart_state",{"state":value})
func _counterpart_rejected(reason:String)->void:
 var messages:Dictionary={"record_region":["Enter the marked receiver court","ادخل ساحة المستقبل المحددة"],"record_ground":["Stand on a supported floor","قف على أرض ثابتة"],"short_recording":["Record a longer route","سجل مساراً أطول"],"record_discontinuity":["Route interrupted","انقطع المسار"],"charge_required":["Recharge before replay","استعد الشحنة قبل الإعادة"],"replay_blocked":["Trace blocked · record again","الأثر محجوب · سجّل مجدداً"]}
 var pair:Array=messages.get(reason,["Trace interrupted","انقطع الأثر"])
 _notice(pair[0],pair[1],1.5)
 _qa_event("counterpart_rejected",{"reason":reason})
func _tick_counterpart(dt:float)->void:
 if counterpart==null or not is_instance_valid(world) or not is_instance_valid(world.orison_system):return
 if counterpart_resume_frames>0:
  counterpart_resume_frames-=1;return
 counterpart.tick(dt,true);world.orison_system.tick(dt,true,player,counterpart)
func _orison_crossed(index:int)->void:
 if counterpart==null:return
 counterpart.reset();counterpart.region=world.orison_system.active_region()
 if campaign.mode=="story" and campaign.mission().task=="counterpart" and campaign.record("counterpart"):
  if index<mission_markers.size():mission_markers[index].mark_done()
  _notice("Physical seal crossed","تم عبور الختم فعلياً")
  _qa_event("orison_crossed",{"receiver":index,"progress":campaign.progress})
## Grounded verification puzzles keep their original physical contract.
## Flight is available again once the puzzle has been completed or in combat
## maps not requiring an active synchronized trace.
func _flight_permitted()->bool:
 if campaign.mode!="story" or mission_complete:return true
 var mission:=campaign.mission()
 if mission.task in ["forge","prism","anchor","foldframe","counterpart"]:return false
 if int(mission.sector)==10:return false
 return true

func _foldframe_busy()->bool:
 return is_instance_valid(player) and player.foldframe!=null and (player.foldframe.compact() or player.foldframe.transitioning())

func _foldframe_started(_target_compact:bool)->void:
 # Prevent a held strike/sprint from surviving a physical stance transition.
 attack_hold=false;sprint_left=0.0
 if is_instance_valid(player):player.touch_sprint=false
func _foldframe_committed(compact:bool)->void:
 if compact:attack_hold=false;sprint_left=0.0
 cooldowns.foldframe=.35
 _notice("Frame compact · combat paused" if compact else "Frame restored · combat ready","الهيكل مطوي · القتال متوقف" if compact else "استُعيد الهيكل · القتال جاهز")
 if is_instance_valid(fx) and is_instance_valid(player):
  fx.sound("foldframe_lock",player.global_position)
  fx.ring(player.global_position,.92,COLORS.foldframe,.32)
 _qa_event("foldframe_committed",{"compact":compact,"energy":player.energy})
func _foldframe_rejected(reason:String)->void:
 if reason=="clearance_blocked":_notice("Not enough clearance to stand","لا مساحة كافية للوقوف")
 elif reason=="ground_required":_notice("Find stable ground","ابحث عن أرض ثابتة")
 elif reason=="charge_required":_notice("Recharge your spark","أعد شحن شرارتك")
 _qa_event("foldframe_rejected",{"reason":reason})

func _show_cinder_outcome()->void:
 _set_state("ending_done")
 if hud:
  var body:=local("The engine's time belongs to its people. Distributed Cadence: Inertia Anchor costs 3 fewer charge.","أصبح توقيت المحرك ملكاً لسكانه. الإيقاع الموزع: تكلفة مرساة القصور أقل بثلاث شحنات.") if campaign.cinder_decision=="cadence" else local("No crossing should end before people are safe. Motion Reserve: Anchor holds 3 seconds longer.","لا ينبغي أن ينتهي المعبر قبل أن يصبح الناس آمنين. احتياطي الحركة: تثبيت أطول بثلاث ثوانٍ.")
  hud.show_cinder_review(body)

func _apply_player_stats(fill:bool)->void:
 if not is_instance_valid(player):return
 var previous_health:float=player.health
 player.restore_stats(int(campaign.upgrades.get("armor",0)),fill,int(campaign.upgrades.get("battery",0)))
 player.post_hit_grace=.50 if campaign.meridian_decision=="shelter" else .30
 if campaign.afterlight_decision=="transmit":player.energy_recovery*=1.10
 if campaign.harbor_decision=="reserve":
  player.max_health+=15.0
  if fill:player.health=player.max_health
  else:player.health=minf(previous_health,player.max_health)

func _set_audio_level(bus:StringName,value:int)->void:
 var index:=AudioServer.get_bus_index(bus)
 if index<0:return
 var ratio:=float(clampi(value,0,100))/100.0
 AudioServer.set_bus_mute(index,ratio<=0.0)
 AudioServer.set_bus_volume_db(index,linear_to_db(maxf(ratio,0.001)))

func _apply_audio_preferences()->void:
 # This cheap path does not reconfigure the renderer, avatar or world.
 _set_audio_level(&"Master",campaign.volume)
 _set_audio_level(&"Effects",campaign.sfx_volume)
 _set_audio_level(&"Ambience",campaign.ambience_volume)
 _set_audio_level(&"Cues",campaign.cue_volume)
 if hud and hud.has_method("set_runtime_preferences"):hud.set_runtime_preferences(campaign.runtime_preferences())

func _apply_runtime_preferences()->void:
 _apply_audio_preferences()
 _apply_sensitivity_preference()
 if player:
  player.reduced_motion=campaign.reduced_motion
  player.set_meta("graphics_preset",campaign.graphics)
 var viewport:=get_viewport()
 # Bilinear scales only 3D; HUD keeps original resolution.
 viewport.scaling_3d_scale=Budget.viewport_scale(campaign.graphics,OS.has_feature("android"),DisplayServer.window_get_size())
 adaptive_resolution.configure(viewport.scaling_3d_scale)
 viewport.msaa_3d=Viewport.MSAA_DISABLED if campaign.graphics=="performance" else (Viewport.MSAA_4X if campaign.graphics=="quality" else Viewport.MSAA_2X)
 if is_instance_valid(fx):fx.set_graphics_profile(campaign.graphics)
 if is_instance_valid(world):
  world.set_graphics_profile(campaign.graphics)
  for light in world.find_children("*","DirectionalLight3D",true,false):
   light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if campaign.graphics=="performance" else (DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if campaign.graphics=="quality" else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
   light.directional_shadow_max_distance=40.0 if campaign.graphics=="performance" else (82.0 if campaign.graphics=="quality" else 56.0)
 if is_instance_valid(player):
  if not player.set_avatar_render_profile(campaign.graphics=="performance"):Budget.apply_actor(player.avatar,campaign.graphics=="performance")
  player.set_gear_render_profile(campaign.graphics=="performance")
  Budget.apply_actor(player.first_person_gear,campaign.graphics=="performance")
  player.apply_module_lens()
 for actor in [nora,companion]:
  if is_instance_valid(actor):Budget.set_actor_profile(actor,campaign.graphics=="performance")
 for actor in get_tree().get_nodes_in_group("enemy"):
  if is_instance_valid(actor) and actor.has_method("set_render_budget"):actor.set_render_budget(campaign.graphics=="performance")
 if hud and hud.has_method("set_runtime_preferences"):hud.set_runtime_preferences(campaign.runtime_preferences())

func _apply_comfort_preferences()->void:
 if is_instance_valid(world) and is_instance_valid(world.prism_system):world.prism_system.set_reduced_motion(campaign.reduced_motion)
 if is_instance_valid(counterpart_visual):counterpart_visual.set_reduced_motion(campaign.reduced_motion)
 if is_instance_valid(player):
  player.reduced_motion=campaign.reduced_motion
  if campaign.reduced_motion and is_instance_valid(player.camera):
   _screen_shake=0.0;player.camera.h_offset=0.0
 if hud and hud.has_method("set_runtime_preferences"):hud.set_runtime_preferences(campaign.runtime_preferences())

func _create_ambience(index:int)->void:
 var path:="res://assets/audio/ambient_%d.wav"%index
 if not ResourceLoader.exists(path):return
 var source:AudioStreamWAV=load(path)
 if source==null:return
 var stream:AudioStreamWAV=source.duplicate();stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_begin=0;stream.loop_end=int(stream.get_length()*stream.mix_rate)
 ambience=AudioStreamPlayer.new();ambience.bus=&"Ambience";ambience.stream=stream;ambience.volume_db=-23.0;live.add_child(ambience)

func _ray(a:Vector3,b:Vector3,mask:int=1|4)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(a,b,mask,[player.get_rid()])
 q.collide_with_areas=false
 return live.get_world_3d().direct_space_state.intersect_ray(q)

func _target_visible(obj:Node3D,origin:Vector3,center:Vector3)->bool:
 var hit:=_ray(origin,center)
 return hit.is_empty() or hit.get("collider")==obj

func _damage_target(target:Node3D,amount:float,impact:Vector3,impact_class:String="")->bool:
 if target==null or not is_instance_valid(target):return false
 if not is_finite(amount) or amount<=0.0:return false
 if target.is_in_group("enemy") and target.has_method("take_damage"):
  var previous:float=float(target.get("health"))
  target.take_damage(amount,(target.global_position-player.global_position).normalized()*0.75)
  if not is_instance_valid(target):return false
  var remaining:float=float(target.get("health"))
  var actual:=maxf(0.0,previous-remaining)
  if actual<=0.0001:return false
  var kind:="break" if remaining<=0.0 else ("guard" if actual+0.001<minf(previous,amount) else "hit")
  if hud:hud.confirm_damage(kind)
  if impact_class=="plasma" and kind!="guard":
   fx.plasma_contact(impact,COLORS.plasma,impact.direction_to(player.global_position))
   if kind=="hit" and target.has_method("plasma_recoil"):
    var recoiled:bool=target.plasma_recoil(target.global_position-player.global_position)
    _qa_event("plasma_recoil",{"applied":recoiled,"enemy":str(target.kind),"actual_damage":actual})
  else:fx.pop(impact,Color("#ffd58a") if kind!="guard" else Color("#a8e8ff"),0.27)
  if qa_telemetry and impact_class in ["arc","plasma"]:_qa_cast_contact("reaction",impact_class,{"damage":actual,"response":kind,"remaining":remaining})
  var impact_started:bool=fx.sound("guard" if kind=="guard" else "impact",impact)
  if qa_telemetry and impact_class in ["arc","plasma"]:_qa_cast_contact("impact_sound",impact_class,{"started":impact_started})
  return true
 if target.is_in_group("destructible"):
  if bool(target.get_meta("broken",false)):return false
  var hp:float=float(target.get_meta("hp",60))-amount
  target.set_meta("hp",hp)
  if hud:hud.confirm_damage("break" if hp<=0 else "hit")
  var indicator:Variant=demolition_markers.get(target.get_instance_id())
  if is_instance_valid(indicator) and indicator.label!=null:
   var amount_text:="  "+str(maxi(0,ceili(hp)))+"/"+str(int(target.get_meta("max_hp",72)))
   _set_marker_caption(indicator,"LOCK"+amount_text,"قفل"+amount_text)
  if impact_class=="plasma":fx.plasma_contact(impact,COLORS.plasma,impact.direction_to(player.global_position))
  else:fx.pop(impact,Color("#ffab61"),0.42)
  fx.sound("impact",impact)
  if hp<=0 and not bool(target.get_meta("broken",false)):
   target.set_meta("broken",true);target.remove_from_group("destructible")
   var pos:=target.global_position
   var is_mission:bool=bool(target.get_meta("mission_target",false))
   var reward:int=int(target.get_meta("salvage",5))
   var marker:Variant=demolition_markers.get(target.get_instance_id())
   if is_instance_valid(marker):marker.mark_done()
   if target is CollisionObject3D:
    target.set_deferred("collision_layer",0)
    target.set_deferred("collision_mask",0)
   target.hide()
   fx.shatter_from(target,pos);fx.sound("shatter",pos);fx.ring(pos,4.0,Color("#ffb760"),0.55);fx.loot(pos,reward)
   target.queue_free()
   if is_mission:campaign.record("demolish");_qa_event("mission_hit",{"kind":"roof_lock","progress":campaign.progress})
   challenge_score+=1
  return true
 return false

func _ability(kind:String)->void:
 if kind=="magnet":return
 if kind in ["arc","pulse","shield","slow","meteor","plasma","thread"] and not PowerCatalog.available(campaign.chapter,not campaign.orison_decision.is_empty()).has(kind):return
 if kind in ["arc","pulse","shield","slow","meteor","plasma","thread"] and power_switch_left>0:return
 if not is_instance_valid(player) or not BASE_CD.has(kind) or float(cooldowns.get(kind,0))>0.01:return
 if kind=="counterpart":
  if not _counterpart_available():return
  counterpart.request();return
 if kind=="foldframe":
  if player.foldframe==null:return
  player.foldframe.request();return
 if _foldframe_busy():
  _notice("Stand to use combat abilities","قف لاستعمال قدرات القتال",.7);return
 if kind=="thread":_start_thread();return
 if kind=="forge":_start_forge();return
 if kind=="prism":_start_prism();return
 if kind=="inertia":_start_inertia();return
 # These two upgrades operate only on positively acquired physical targets.
 # An empty or obstructed acquisition never spends charge or starts cooldown.
 var jammed:Array=[];var cascade:Dictionary={}
 if kind=="slow":
  jammed=_servo_jam_targets()
  if jammed.is_empty():_notice("Aim the jammer at a visible machine","وجّه المعطّل نحو آلة مرئية",.9);return
 elif kind=="meteor":
  cascade=_cascade_acquire()
  if cascade.is_empty():_notice("Aim Cascade at a conductive target","صوّب دائرة التتابع نحو هدف موصل",.9);return
 if not player.pay_energy(float(COST[kind])):
  _notice("Recharge your spark","أعد شحن شرارتك",0.8);return
 cooldowns[kind]=BASE_CD[kind]
 if qa_telemetry and kind in ["arc","plasma"]:_qa_cast_contact("input",kind,{})
 player.animate_attack(kind)
 _qa_event("ability",{"kind":kind,"energy":player.energy})
 if campaign.haptics and OS.has_feature("mobile"):Input.vibrate_handheld(18 if kind=="arc" else 30)
 var origin:Vector3=player.camera.global_position
 var forward:Vector3=-player.camera.global_transform.basis.z.normalized()
 var center:Vector3=player.global_position+Vector3.UP*0.9
 var shot_origin:Vector3=player.global_position+Vector3.UP*1.28+player.global_transform.basis.x*0.36
 if kind in ["arc","plasma"]:
  var distance:=38.0 if kind=="plasma" else 32.0
  var h:=_ray(origin,origin+forward*distance)
  var end:Vector3=h.get("position",origin+forward*distance)
  # Never shoot through cover between the hero and camera-aligned reticle.
  var direct:=_ray(shot_origin,end+shot_origin.direction_to(end)*0.15)
  if not direct.is_empty():h=direct;end=h.position
  # Authoritative collision stays body-to-aim checked. Visual origins follow
  # the actual palm during the cast and smoothly update with FPP/TPP handoff.
  var muzzle:=Callable(player,"cast_visual_origin")
  if qa_telemetry:_qa_cast_contact("pose",kind,{"weight":player.cast_pose.weight,"palm":str(muzzle.call()),"camera":player.camera_mode})
  if kind=="plasma":fx.tracked_plasma(muzzle,end,COLORS.plasma,player.camera_mode=="tpp")
  else:
   if player.camera_mode=="tpp":fx.tracked_arc(muzzle,end,COLORS.arc)
   else:fx.arc(shot_origin,end,COLORS.arc)
  if qa_telemetry:_qa_cast_contact("emission",kind,{"end":str(end),"target":str(h.get("collider")),"collision":not h.is_empty()})
  var shot_started:bool=fx.sound(kind,muzzle.call())
  if qa_telemetry:_qa_cast_contact("sound",kind,{"started":shot_started})
  if h.get("collider") is Node3D:
   var collider:Node3D=h.collider
   var world_contact:=not collider.is_in_group("enemy") and not collider.is_in_group("destructible")
   var damaged:=_damage_target(collider,(74.0 if kind=="plasma" else 32.0)*(1.0+0.15*int(campaign.upgrades.get("conductor",0))),end,kind)
   # A miss in empty air does not fake a surface impact. A solid surface
   # does get a plasma contact burst, distinct from shield resistance.
   if kind=="plasma" and world_contact:fx.plasma_contact(end,COLORS.plasma,end.direction_to(shot_origin))
   if qa_telemetry:_qa_cast_contact("contact",kind,{"damage_applied":damaged,"end":str(end),"world_contact":world_contact})
  elif qa_telemetry:_qa_cast_contact("contact",kind,{"damage_applied":false,"end":str(end),"world_contact":false})
 elif kind=="pulse":
  var level:int=int(campaign.upgrades.get("cannon",0));var radius:=5.4+0.8*level
  fx.signal_wave(player.global_position,radius,COLORS.pulse,"pulse",0.68);fx.pop(center,COLORS.pulse,0.9);fx.sound("pulse",center)
  _radial_damage(center,radius,37.0+13.0*level)
  for marker in mission_markers:
   if not is_instance_valid(marker) or not bool(marker.get_meta("relay_locked",false)) or str(marker.get_meta("relay_mode",""))!="frozen":continue
   if marker.global_position.distance_to(player.global_position)<=radius and _target_visible(marker,center,marker.global_position+Vector3.UP*0.8):
    marker.set_relay_visual("frozen",false,int(marker.get_meta("relay_index",0)))
    _set_marker_caption(marker,"CONDUIT · OPEN","القناة · مفتوحة")
    fx.ring(marker.global_position,1.8,Color("#9be9ff"),0.35);fx.sound("relay",marker.global_position)
    _notice("Ice shattered · Activate conduit","تكسر الجليد · فعّل القناة")
 elif kind=="shield":
  player.give_shield(3.0+float(campaign.upgrades.get("shield",0))*1.25+(1.25 if campaign.afterlight_decision=="preserve" else 0.0))
  _shield_vfx_duration=player.shield_left
  _show_shield();fx.signal_wave(player.global_position,2.4,COLORS.shield,"shield",0.45);fx.sound("shield",center)
 elif kind=="slow":
  slow_time=5.0
  for record in jammed:
   var enemy:Node3D=record.node
   if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():continue
   enemy.apply_slow(5.0,0.45)
   fx.arc(shot_origin,record.at,COLORS.slow);fx.pop(record.at,COLORS.slow,.48)
   fx.sound("servo_jam",record.at)
  _qa_event("servo_jam",{"targets":jammed.size(),"world_time_scale":Engine.time_scale})
 elif kind=="meteor":
  _discharge_cascade(cascade,shot_origin)

 if kind in ["pulse","arc","shield"]:_try_resonance(kind,center)

## Acquisition is performed against the actual camera and body-aligned contact
## origin. This prevents third-person corner peeking from acquiring through cover.
func _servo_jam_targets()->Array:
 var records:Array=[]
 var origin:Vector3=player.global_position+Vector3.UP*1.15
 var f:Vector3=-player.camera.global_basis.z
 for n in get_tree().get_nodes_in_group("enemy"):
  if not is_instance_valid(n) or not n is Node3D or not live.is_ancestor_of(n) or n.is_queued_for_deletion() or not n.has_method("apply_slow"):continue
  var at:Vector3=n.global_position+Vector3.UP*.95
  var d:=at-origin
  if d.length()>IndustrialTools.JAM_RANGE or IndustrialTools.flat_direction(d).dot(IndustrialTools.flat_direction(f))<IndustrialTools.JAM_DOT:continue
  records.append({"id":n.get_instance_id(),"node":n,"at":at,"visible":_target_visible(n,origin,at)})
 return IndustrialTools.jam_candidates(records,origin,f)

func _conductive_target(n:Variant)->bool:
 return is_instance_valid(n) and n is Node3D and live.is_ancestor_of(n) and not n.is_queued_for_deletion() and (n.is_in_group("enemy") or (n.is_in_group("destructible") and not bool(n.get_meta("broken",false))))

func _cascade_acquire()->Dictionary:
 var eye:Vector3=player.camera.global_position
 var forward:Vector3=-player.camera.global_basis.z.normalized()
 var shot:Vector3=player.global_position+Vector3.UP*1.28+player.global_basis.x*.36
 var h:=_ray(eye,eye+forward*24.0)
 var target:Variant=h.get("collider")
 if not _conductive_target(target):return {}
 var at:Vector3=h.position
 var direct:=_ray(shot,at+shot.direction_to(at)*.15)
 if not direct.is_empty() and direct.get("collider")!=target:return {}
 return {"node":target,"id":target.get_instance_id(),"at":at}

func _cascade_visible(from_node:Node3D,to_node:Node3D,a:Vector3,b:Vector3)->bool:
 var exclusions:Array[RID]=[player.get_rid()]
 if is_instance_valid(from_node) and from_node is CollisionObject3D:exclusions.append(from_node.get_rid())
 var query:=PhysicsRayQueryParameters3D.create(a,b,1|4,exclusions)
 query.collide_with_areas=false
 var h:=live.get_world_3d().direct_space_state.intersect_ray(query)
 return h.is_empty() or h.get("collider")==to_node

func _discharge_cascade(first:Dictionary,shot_origin:Vector3)->void:
 var visited:Dictionary={};var current:=first;var from:=shot_origin
 var targets:=0
 for index in IndustrialTools.CASCADE_DAMAGE.size():
  if current.is_empty() or not _conductive_target(current.get("node")):break
  var node:Node3D=current.node;var at:Vector3=node.global_position+Vector3.UP*.85
  visited[int(current.id)]=true
  fx.arc(from,current.at,COLORS.meteor);fx.pop(current.at,COLORS.meteor,.6 if index==0 else .38)
  fx.sound("cascade_charge" if index==0 else "cascade_link",current.at,-2.0*index)
  _damage_target(node,IndustrialTools.CASCADE_DAMAGE[index],current.at)
  targets+=1;from=at
  # Search the next valid conductor AFTER the actual damage. Never hit twice,
  # never arc through a wall, never treat an empty spot as a target.
  var records:Array=[]
  for n in get_tree().get_nodes_in_group("enemy")+get_tree().get_nodes_in_group("destructible"):
   if not _conductive_target(n) or visited.has(n.get_instance_id()):continue
   var endpoint:Vector3=n.global_position+Vector3.UP*.85
   if endpoint.distance_to(at)>IndustrialTools.CASCADE_RANGE:continue
   records.append({"node":n,"id":n.get_instance_id(),"at":endpoint,"visible":_cascade_visible(node,n,at,endpoint)})
  current=IndustrialTools.cascade_next(records,at,visited)
 _qa_event("relay_cascade",{"targets":targets,"unique":visited.size()})

func _try_resonance(kind:String,center:Vector3)->void:
 if campaign.mode!="story" or campaign.chapter!=Campaign.AFTERLIGHT_FIRST:return
 for marker:Node3D in mission_markers:
  if not is_instance_valid(marker) or marker.completed or str(marker.get_meta("relay_mode",""))!="resonance" or not bool(marker.get_meta("relay_locked",false)):continue
  var spec:Dictionary=RESONANCE[int(marker.get_meta("relay_index"))]
  if spec.power!=kind or marker.global_position.distance_to(player.global_position)>5.4:continue
  if not _target_visible(marker,center,marker.global_position+Vector3.UP*.8):continue
  if kind=="shield":
   if player.shield_left<=0 or player.invincible_left>0:continue
   var before:float=player.health
   fx.signal_wave(marker.global_position,5.4,COLORS.shield,"shield",0.65)
   player.take_damage(12.0,marker.global_position)
   if not is_equal_approx(before-player.health,2.4) or state!="play":continue
  marker.set_relay_visual("resonance",false,int(marker.get_meta("relay_index")))
  _set_marker_caption(marker,"THREAD · ALIGN","خيط الصدى · محاذاة")
  fx.ring(marker.global_position,2.4,Color("#c6f38e"),.65);fx.sound("relay",marker.global_position)
  _notice("Instrument tuned · Aim Echo Thread","تم ضبط الجهاز · صوّب خيط الصدى")
  _qa_event("instrument_tuned",{"power":kind,"index":int(marker.get_meta("relay_index"))})
  return

func _inertia_unlocked()->bool:
 return campaign.chapter>=Campaign.CINDER_FIRST and campaign.meridian_decision in ["broadcast","shelter"] and is_instance_valid(world) and is_instance_valid(world.inertia_system)

func _inertia_target()->String:
 if not _inertia_unlocked() or not is_instance_valid(player):return ""
 var sys=world.inertia_system
 var origin:Vector3=player.camera.global_position;var direction:Vector3=-player.camera.global_basis.z
 var chosen:="";var score:=-1.0
 for id:String in sys.stations:
  var station:Node3D=sys.stations[id];var at:Vector3=sys.target_position(id);var delta:=at-origin
  var dot:=delta.normalized().dot(direction)
  if delta.length()>12.0 or dot<.94 or dot<score:continue
  if not _target_visible(station,origin,at) or not _target_visible(station,player.global_position+Vector3.UP*1.28,at):continue
  chosen=id;score=dot
 return chosen

func _inertia_price()->float:
 return COST.inertia-(3.0 if campaign.cinder_decision=="cadence" else 0.0)

func _cancel_inertia(announce:bool)->void:
 if inertia_pending_id.is_empty():return
 inertia_pending_id="";inertia_pending_left=0.0
 if announce:_notice("Anchor disarmed","أُلغي تجهيز المرساة",1.2)
 _qa_event("inertia_disarm",{"reason":"cancelled"})

func _start_inertia()->void:
 if not inertia_pending_id.is_empty():
  _cancel_inertia(true);return
 if not _inertia_unlocked():_notice("Inertia Anchor requires a Cinder station","تتطلب مرساة القصور محطة في الدوامة");return
 var sys=world.inertia_system
 var chosen:=_inertia_target()
 if chosen.is_empty():_notice("Aim at an Anchor station","صوّب نحو محطة المرساة");return
 var reason:String=sys.can_anchor(chosen)
 if not reason.is_empty():
  if reason=="align":
   if campaign.anchor_assist:
    if player.energy+.001<_inertia_price():_notice("Recharge your spark","أعد شحن شرارتك");return
    inertia_pending_id=chosen;inertia_pending_left=ANCHOR_ARM_SECONDS
    _notice("Anchor armed · Tap again to cancel" if touch_enabled else "Anchor armed · Press K to cancel","المرساة جاهزة · اضغط ثانية للإلغاء" if touch_enabled else "المرساة جاهزة · اضغط K للإلغاء",ANCHOR_ARM_SECONDS)
    _qa_event("inertia_arm",{"station":chosen,"seconds":inertia_pending_left})
   else:_notice("Wait for alignment","انتظر المحاذاة")
  elif reason=="occupied":_notice("Clear the occupied deck first","أخلِ السطح المشغول أولاً")
  else:_notice("Mechanism already anchored","الآلية مثبتة بالفعل")
  return
 _commit_inertia(chosen)

func _tick_inertia(dt:float)->void:
 if inertia_pending_id.is_empty():return
 inertia_pending_left=maxf(0.0,inertia_pending_left-dt)
 if not campaign.anchor_assist or inertia_pending_left<=0 or not _inertia_unlocked() or not is_instance_valid(player) or not player.active:
  _cancel_inertia(true);return
 var chosen:=_inertia_target()
 if chosen!=inertia_pending_id or player.energy+.001<_inertia_price() or float(cooldowns.get("inertia",0))>.01:
  _cancel_inertia(true);return
 var reason:String=world.inertia_system.can_anchor(chosen)
 if reason=="align":return
 if not reason.is_empty():_cancel_inertia(true);return
 # The pending consent only applies to this aimed station. Only an actual
 # physical alignment can call the same normal commit path and pay once.
 inertia_pending_id="";inertia_pending_left=0.0
 _commit_inertia(chosen)

func _commit_inertia(chosen:String)->void:
 var sys=world.inertia_system
 var price:float=_inertia_price()
 if player.energy+.001<price:_notice("Recharge your spark","أعد شحن شرارتك");return
 if not sys.try_anchor(chosen):return
 player.pay_energy(price);cooldowns.inertia=BASE_CD.inertia;player.animate_attack("inertia")
 var position:Vector3=sys.target_position(chosen)
 fx.beam(player.global_position+Vector3.UP*1.28,position,.11,COLORS.inertia,.42)
 fx.ring(position,1.9,COLORS.inertia,.65);fx.sound("anchor",position)
 _notice("Mechanism anchored · Cross safely","ثُبّتت الآلية · اعبر بأمان",2.5)
 _qa_event("ability",{"kind":"inertia","station":chosen,"energy":player.energy,"hold":sys.hold_left})
 for marker:Node3D in mission_markers:
  if is_instance_valid(marker) and not marker.completed and str(marker.get_meta("inertia_station",""))==chosen and sys.bridges.has(chosen):
   marker.global_position=Vector3(0,.15,float(sys.bridges[chosen].far)-1.5)
   _set_marker_caption(marker,"CROSS NOW","اعبر الآن")
func _inertia_crossed(id:String)->void:
 if campaign.mode=="story" and campaign.mission().task=="anchor" and campaign.record("anchor"):
  campaign.add_scrap(10)
  for marker:Node3D in mission_markers:
   if is_instance_valid(marker) and str(marker.get_meta("inertia_station",""))==id:marker.mark_done()
  _notice("Crossing verified · +10 scrap","تم التحقق من العبور · +١٠ خردة")
 _qa_event("inertia_crossing",{"id":id,"progress":campaign.progress})
func _inertia_released(id:String)->void:
 if qa_telemetry and is_instance_valid(world) and is_instance_valid(world.inertia_system) and is_instance_valid(player):
  var p:Vector3=player.global_position
  var sys=world.inertia_system
  _qa_event("inertia_released",{"id":id,"pos":[p.x,p.y,p.z],"crossed":sys.crossed(id),"grounded":player.is_on_floor()})
 if not is_instance_valid(world) or not is_instance_valid(world.inertia_system) or not world.inertia_system.bridges.has(id) or world.inertia_system.crossed(id):return
 for marker:Node3D in mission_markers:
  if is_instance_valid(marker) and not marker.completed and str(marker.get_meta("inertia_station",""))==id:
   marker.global_position=world.inertia_system.stations[id].global_position+Vector3(0,0,-2.0)
   _set_marker_caption(marker,"INTAKE · ALIGN" if id=="intake" else "RETURN · ALIGN","السحب · محاذاة" if id=="intake" else "العودة · محاذاة")

func _inertia_ward_changed(open:bool)->void:
 if is_instance_valid(active_boss) and active_boss.has_method("set_inertia_exposed"):
  active_boss.set_inertia_exposed(open)
  _notice("Ward anchored · Strike now","ثُبّت الحاجز · اضرب الآن",2.0) if open else _notice("Ward restored","استعاد الحاجز",1.0)
 _qa_event("inertia_ward",{"open":open})

func _prism_unlocked()->bool:
 return campaign.chapter>=Campaign.MERIDIAN_FIRST and campaign.harbor_decision in ["blueprints","reserve"] and is_instance_valid(world) and is_instance_valid(world.prism_system)

func _start_prism()->void:
 if not _prism_unlocked():
  _notice("Prism Link requires a Meridian junction","يتطلب رابط المنشور وصلة في الزوال");return
 var origin:Vector3=player.camera.global_position;var direction:Vector3=-player.camera.global_basis.z
 var selected:Node3D=null;var score:=-1.0
 for id in world.prism_system.stations:
  if not world.prism_system.can_turn(str(id)):continue
  var node:Node3D=world.prism_system.station(str(id))
  var at:Vector3=node.global_position
  var dot:=origin.direction_to(at).dot(direction)
  if player.global_position.distance_to(at)>10.0 or dot<.975 or dot<=score:continue
  if not _target_visible(node,origin,at) or not _target_visible(node,player.global_position+Vector3.UP*1.28,at):continue
  selected=node;score=dot
 if selected==null:_notice("Aim at an available prism","صوّب نحو منشور متاح");return
 var price:float=5.0 if campaign.meridian_decision=="broadcast" else float(COST.prism)
 if player.energy+.001<price:_notice("Recharge your spark","أعد شحن شرارتك");return
 var id:=str(selected.get_meta("prism_id"))
 if world.prism_system.request_turn(id)!="started":return
 player.pay_energy(price);cooldowns.prism=BASE_CD.prism;player.animate_attack("prism")
 fx.beam(player.global_position+Vector3.UP*1.28,selected.global_position,.10,COLORS.prism,.42)
 fx.sound("prism",selected.global_position)
 _notice("Prism turning","يدور المنشور",1.0)
 _qa_event("ability",{"kind":"prism","station":id,"energy":player.energy})

func _prism_turned(id:String,orientation:int)->void:
 _qa_event("prism_turned",{"station":id,"orientation":orientation})

func _prism_route_changed(solved:bool,_powered:int)->void:
 for marker:Node3D in mission_markers:
  if is_instance_valid(marker) and not marker.completed and marker.has_meta("prism_receiver"):
   _set_marker_caption(marker,"RECEIVER · VERIFY" if solved else "RECEIVER · LINK REQUIRED","المستقبل · تحقق" if solved else "المستقبل · يتطلب رابطاً")
 _qa_event("prism_route",{"solved":solved})

func _prism_ward_changed(open:bool)->void:
 if is_instance_valid(active_boss) and active_boss.has_method("set_prism_exposed"):
  active_boss.set_prism_exposed(open)
  _notice("Ward redirected · Strike now","أعيد توجيه الحاجز · اضرب الآن",2.0) if open else _notice("Ward restored","استُعيد الحاجز",1.0)
 _qa_event("prism_ward",{"open":open})

func _forge_unlocked()->bool:
 return campaign.chapter>=Campaign.HARBOR_FIRST and campaign.afterlight_decision in ["transmit","preserve"] and is_instance_valid(world) and is_instance_valid(world.forge_system)

func _prepare_forge_markers(spans:bool)->void:
 for spec:Dictionary in sector_data.get("forge_sockets",[]):
  if (spec.type=="span")!=spans:continue
  var id:=str(spec.id)
  if world.forge_system.is_ready(id):continue
  var marker:=_waypoint(spec.socket,"FORGE · SPAN" if spans else "FORGE · COVER","نسج · جسر" if spans else "نسج · ساتر",Color("#9ce0b1"))
  marker.set_meta("forge_id",id);marker.set_meta("forge_survey",false)
  forge_markers[id]=marker
  if spans:mission_markers.append(marker)

func _start_forge()->void:
 if not _forge_unlocked():
  _notice("Lattice Forge requires a harbor socket","يتطلب نسج الشبكة مقبساً في المرفأ");return
 var origin:Vector3=player.camera.global_position
 var direction:Vector3=-player.camera.global_basis.z
 var candidate:Node3D=null;var best:=-1.0
 for marker:Node3D in forge_markers.values():
  if not is_instance_valid(marker) or marker.completed or bool(marker.get_meta("forge_survey",false)):continue
  var id:=str(marker.get_meta("forge_id"))
  if world.forge_system.status(id)!="empty":continue
  var center:=marker.global_position+Vector3.UP*1.26
  var score:=origin.direction_to(center).dot(direction)
  if player.global_position.distance_to(marker.global_position)>7.0 or score<.985 or score<=best:continue
  if not _target_visible(marker,player.global_position+Vector3.UP*1.28,center) or not _target_visible(marker,origin,center):continue
  candidate=marker;best=score
 if candidate==null:_notice("Aim at an unbuilt Forge socket","صوّب نحو مقبس نسج غير مبني");return
 var cost:float=float(COST.forge)-(4.0 if campaign.harbor_decision=="blueprints" else 0.0)
 if player.energy+0.001<cost:_notice("Recharge your spark","أعد شحن شرارتك");return
 var id:=str(candidate.get_meta("forge_id"))
 var result:String=world.forge_system.request(id)
 if result!="started":
  _notice("Construction space occupied","مساحة البناء مشغولة");return
 player.pay_energy(cost);forge_spending[id]=cost;cooldowns.forge=BASE_CD.forge;player.animate_attack("forge")
 _set_marker_caption(candidate,"FORGE · BUILDING","نسج · بناء")
 fx.ring(candidate.global_position,2.4,COLORS.forge,.7);fx.sound("forge",candidate.global_position)
 _notice("Reconstructing physical lattice","إعادة بناء الشبكة المادية")
 _qa_event("ability",{"kind":"forge","energy":player.energy,"socket":id})

func _forge_built(id:String)->void:
 forge_spending.erase(id)
 if not forge_markers.has(id):return
 var marker:Node3D=forge_markers[id];var spec:Dictionary=world.forge_system.specs[id]
 if spec.type=="span":
  marker.global_position=spec.survey;marker.set_meta("forge_survey",true)
  _set_marker_caption(marker,"CROSSING · VERIFY","المعبر · تحقق")
  _notice("Crossing ready · Walk across and verify","المعبر جاهز · اعبر وتحقق")
 else:
  marker.mark_done();_notice("Physical cover ready","الساتر المادي جاهز")
 fx.ring(Vector3(spec.center)+Vector3.UP*.4,2.8,COLORS.forge,.65);fx.sound("relay",Vector3(spec.center))
 _qa_event("forge_built",{"socket":id})

func _forge_rejected(id:String)->void:
 if is_instance_valid(player) and forge_spending.has(id):player.energy=minf(player.max_energy,player.energy+float(forge_spending[id]))
 forge_spending.erase(id);cooldowns.forge=.5
 if forge_markers.has(id):_set_marker_caption(forge_markers[id],"FORGE · CLEAR SITE","نسج · أخل الموقع")
 _notice("Construction interrupted · Charge refunded","توقف البناء · استعيدت الشحنة")

func _thread_unlocked()->bool:
 return campaign.chapter>=Campaign.AFTERLIGHT_FIRST and campaign.ending in ["awaken","wait"]

func _thread_center(target:Node3D)->Vector3:
 return target.global_position+Vector3.UP*(1.26 if target.has_meta("thread_attuned") else (float(target.get("_profile").get("height",1.7))*.55))

func _thread_valid(target:Node3D)->bool:
 if not is_instance_valid(target) or not is_instance_valid(player) or not live.is_ancestor_of(target):return false
 var instrument:=target.has_meta("thread_attuned")
 if instrument:
  if target.completed or bool(target.get_meta("relay_locked",true)) or bool(target.get_meta("thread_attuned",false)):return false
 elif not target.is_in_group("enemy") or target.health<=0:return false
 var at:=_thread_center(target)
 var direction:Vector3=-player.camera.global_basis.z
 var origin:Vector3=player.camera.global_position
 var from:Vector3=player.global_position+Vector3.UP*1.28
 var limit:=9.0 if instrument else 14.0
 if from.distance_to(at)>limit or origin.direction_to(at).dot(direction)<.990:return false
 return _target_visible(target,from,at) and _target_visible(target,origin,at)

func _start_thread()->void:
 if not _thread_unlocked():
  _notice("Echo Thread unlocks in Afterlight","ينفتح خيط الصدى في أفترلايت");return
 if is_instance_valid(thread_target):return
 var candidate:Node3D=null;var best:=-1.0
 var origin:Vector3=player.camera.global_position
 var direction:Vector3=-player.camera.global_basis.z
 var pool:Array=mission_markers.duplicate()
 pool.append_array(get_tree().get_nodes_in_group("enemy"))
 for n in pool:
  if not n is Node3D or not _thread_valid(n):continue
  var score:float=origin.direction_to(_thread_center(n)).dot(direction)
  if score>best:best=score;candidate=n
 if candidate==null:
  _notice("Aim Echo Thread at a tuned instrument or enemy","صوّب خيط الصدى نحو جهاز مضبوط أو خصم",1.5);return
 if not player.pay_energy(float(COST.thread)):
  _notice("Recharge your spark","أعد شحن شرارتك");return
 cooldowns.thread=BASE_CD.thread
 thread_target=candidate;thread_elapsed=0.0
 if not is_instance_valid(thread_visual):
  thread_visual=EchoThread.new();live.add_child(thread_visual)
 player.animate_attack("thread")
 fx.sound("thread",player.global_position)
 if campaign.haptics and OS.has_feature("mobile"):Input.vibrate_handheld(24)
 _notice("Hold your aim · Weaving signature","ثبّت التصويب · نسج البصمة",1.2)
 _qa_event("ability",{"kind":"thread","energy":player.energy})

func _cancel_thread(announce:bool)->void:
 if is_instance_valid(thread_target) and announce:_notice("Thread interrupted","انقطع خيط الصدى",1.4)
 thread_target=null;thread_elapsed=0.0
 if is_instance_valid(thread_visual):thread_visual.hide()

func _update_thread(dt:float)->void:
 if not is_instance_valid(thread_target):
  _cancel_thread(false);return
 if not _thread_valid(thread_target):
  _cancel_thread(true);return
 thread_elapsed+=dt
 var origin:Vector3=player.global_position+Vector3.UP*1.28+player.global_basis.x*.36
 if player.camera_mode=="fpp" and is_instance_valid(player.first_person_gear):origin=player.first_person_gear.to_global(Vector3(0,.025,-.54))
 var target_pos:=_thread_center(thread_target)
 thread_visual.track(origin,target_pos,thread_elapsed)
 if thread_elapsed<THREAD_DURATION:return
 if thread_target.has_meta("thread_attuned"):
  thread_target.set_meta("thread_attuned",true)
  _set_marker_caption(thread_target,"SIGNATURE · READY","بصمة · جاهزة")
  _notice("Signature woven · Activate instrument","نُسجت البصمة · فعّل الجهاز")
  _qa_event("thread_completed",{"target":"instrument","index":int(thread_target.get_meta("relay_index")),"duration":thread_elapsed})
 else:
  thread_target.reveal_echo(6.0)
  # A successfully completed channel disrupts ordinary machines; boss guards
  # stay authoritative, and the channel never bypasses puzzle ward conditions.
  if not thread_target.is_boss:
   thread_target.apply_slow(3.0,.45);thread_target.stagger(.65)
  _notice("Echo traced · Signal disrupted","انكشف الصدى · تعطلت الإشارة")
  _qa_event("thread_completed",{"target":"enemy","duration":thread_elapsed})
 fx.pop(target_pos,COLORS.thread,.55);fx.ring(thread_target.global_position,1.6,COLORS.thread,.55)
 fx.sound("relay",target_pos)
 _cancel_thread(false)

func _deep_blackout_chapter()->bool:
 return is_instance_valid(world) and DeepBlackout.applies(int(world._sector),campaign.chapter,campaign.mode)

func _sync_deep_blackout()->void:
 if not is_instance_valid(deep_blackout):return
 deep_blackout.set_blackout(_deep_blackout_chapter() and state not in ["menu","loading","cinematic"] and not lamp_on)

# The target readout must not act as a free radar in optical darkness.
# The aim ray already performs the physical occlusion query; this adds range.
func _optical_target_readable(target:Node3D)->bool:
 if not _deep_blackout_chapter():return true
 if not lamp_on or not is_instance_valid(player):return false
 return player.camera.global_position.distance_to(target.global_position+Vector3.UP*.8)<=player.lamp.spot_range

func _update_lamp(dt:float)->void:
 if not lamp_available or not lamp_on:return
 if not player.pay_energy(dt*1.5):
  lamp_on=false;player.lamp.visible=false;_sync_deep_blackout();_notice("Lamp depleted","نفدت شحنة المصباح");_refresh_hud();return
 lamp_tick-=dt
 if lamp_tick>0.0:return
 lamp_tick=0.2
 var origin:Vector3=player.camera.global_position
 var fwd:Vector3=-player.camera.global_basis.z
 for enemy in get_tree().get_nodes_in_group("enemy"):
  if not live.is_ancestor_of(enemy) or str(enemy.kind)!="erased":continue
  var v:Vector3=enemy.global_position+Vector3.UP*0.9-origin
  if v.length()<14.0 and v.normalized().dot(fwd)>0.94 and _target_visible(enemy,origin,origin+v):
   if enemy.has_method("apply_slow"):enemy.apply_slow(0.45,0.6)

func _radial_damage(center:Vector3,radius:float,damage:float)->void:
 var candidates=get_tree().get_nodes_in_group("enemy")+get_tree().get_nodes_in_group("destructible")
 for e in candidates:
  if not is_instance_valid(e) or not live.is_ancestor_of(e) or e.is_queued_for_deletion():continue
  var p:Vector3=e.global_position+Vector3.UP*0.85
  var distance:float=center.distance_to(p)
  if distance<=radius and _target_visible(e,center,p):
   _damage_target(e,damage*(1.0-0.30*distance/radius),p)

func _show_shield()->void:
 if is_instance_valid(_shield_mesh):return
 var mesh:=IndustrialTools.deflector_mesh()
 _shield_mesh=MeshInstance3D.new();_shield_mesh.mesh=mesh
 var m:=ShaderMaterial.new();m.shader=SHIELD_LATTICE
 _shield_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _shield_mesh.material_override=m;player.add_child(_shield_mesh);_shield_mesh.position.y=0.8
 _shield_flash=0.0

func _physics_process(dt:float)->void:
 if state!="play" or not is_instance_valid(player):return
 if qa_telemetry and player.camera_mode=="tpp" and player.cast_pose.valid() and player.cast_pose.weight>.94:
  var witness:="%d:%d"%[player.get_instance_id(),player.cast_pose.serial]
  if witness!=qa_cast_witness:
   qa_cast_witness=witness
   var right:Vector3=player.hero_actor.to_local(player.cast_pose.palm(true).global_position)
   var left:Vector3=player.hero_actor.to_local(player.cast_pose.palm(false).global_position)
   _qa_event("cast_peak",{"kind":player.cast_pose.kind,"camera":"tpp","right_y":right.y,"right_z":right.z,"left_y":left.y,"left_z":left.z,"separation":right.distance_to(left)})
 player.flight_allowed=_flight_permitted()
 if not player.flight_allowed:player.stop_flight()
 power_switch_left=maxf(0.0,power_switch_left-dt)
 for k in cooldowns:cooldowns[k]=maxf(float(cooldowns[k])-dt,0)
 sprint_left=maxf(0.0,sprint_left-dt);player.touch_sprint=sprint_left>0
 radio_time=maxf(0.0,radio_time-dt);_story_beats()
 magnet_time=maxf(0.0,magnet_time-dt);slow_time=maxf(0.0,slow_time-dt);notice_time=maxf(0.0,notice_time-dt)
 if is_instance_valid(_shield_mesh):
  if player.shield_left<=0:_shield_mesh.queue_free();_shield_mesh=null
  else:
   _shield_flash=maxf(_shield_flash-dt,0.0)
   _shield_mesh.material_override.set_shader_parameter("charge",clampf(player.shield_left/maxf(.01,_shield_vfx_duration),0.0,1.0))
   _shield_mesh.material_override.set_shader_parameter("hit_flash",_shield_flash/.20)
 if companion_brain!=null and is_instance_valid(companion):
  var scan_markers:Array=mission_markers if campaign.mode=="story" and campaign.mission().task in ["relay","prism","anchor","counterpart"] else []
  companion_brain.tick(dt,scan_markers,get_tree().get_nodes_in_group("enemy") if companion_brain._sample_time<=dt else [],radio_time<=0 and campaign.mode=="story")
  var cue:String=companion_brain.consume_cue()
  if radio_time<=0 and campaign.mode=="story":
   if cue=="threat":_speak("ZEZ","زيز","Contact in sight. Keep an eye on the open approach.","هدف في مجال الرؤية. راقب الممر المفتوح.",3.0)
   elif cue=="terminal":
    match campaign.mission().task:
     "prism":_speak("ZEZ","زيز","The receiver is close. Follow the physical light route before disturbing it.","المستقبل قريب. تتبع مسار الضوء الفعلي قبل تغييره.",3.5)
     "anchor":_speak("ZEZ","زيز","An anchor is in view. Check the moving structure before you cross.","المرساة في مجال الرؤية. تحقق من البنية المتحركة قبل العبور.",3.5)
     "counterpart":_speak("ZEZ","زيز","There is a receiver ahead. Leave room to retrace your movement.","يوجد مستقبل أمامنا. اترك مساحة لتتبّع حركتك مجدداً.",3.5)
     _: _speak("ZEZ","زيز","A relay is in sight. Check its status before you move on.","مرحّل في مجال الرؤية. تحقق من حالته قبل المتابعة.",3.5)
 if is_instance_valid(nora):
  var desired_yaw:=nora_idle_yaw
  if player.global_position.distance_to(nora.global_position)<4.2 and _field_record_visible(nora):
   var offset:Vector3=player.global_position-nora.global_position
   desired_yaw=atan2(-offset.x,-offset.z)
  nora.rotation.y=lerp_angle(nora.rotation.y,desired_yaw,minf(1.0,dt*3.0))
 if attack_hold:_ability("arc")
 _update_lamp(dt);_update_thread(dt);_tick_inertia(dt)
 _tick_counterpart(dt)
 var got:int=fx.move_loot(player,dt,false,0.0,1.4+.3*int(campaign.upgrades.get("collector",0)))
 if got>0:
  campaign.add_scrap(got);fx.sound("core_collect" if fx.last_collected_core_scrap>0 else "collect",player.global_position)
  if fx.last_collected_core_scrap>0:
   if got==fx.last_collected_core_scrap:_notice("Guardian core · +%d scrap"%got,"استُعيد قلب الحارس · +%d خردة"%got,2.2)
   else:_notice("Loot +%d · core %d"%[got,fx.last_collected_core_scrap],"غنائم +%d · قلب الحارس %d"%[got,fx.last_collected_core_scrap],2.2)
  else:_notice("+%d scrap"%got,"+%d خردة"%got,1.2)
 if campaign.mode=="story":
  if foundry_path!=null and campaign.mission().task=="foldframe":
   var crossed:int=foundry_path.sample(player)
   if crossed>=0 and campaign.record("foldframe"):
    if crossed<mission_markers.size() and is_instance_valid(mission_markers[crossed]):mission_markers[crossed].mark_done()
    campaign.add_scrap(8);_notice("Physical crossing verified","تم التحقق من العبور")
    _qa_event("foundry_crossing",{"duct":crossed,"progress":campaign.progress})
  if campaign.mission().task=="survive" and not mission_complete:
   campaign.elapsed+=dt
   if int(campaign.elapsed)>campaign.progress:campaign.record("survive",int(campaign.elapsed)-campaign.progress)
   wave_timer-=dt
   if wave_timer<=0:
    wave_timer=6.0
    _spawn_wave()
  if campaign.ready_to_advance():_on_mission_complete()
  if is_instance_valid(active_boss):
   for marker in mission_markers:
    if is_instance_valid(marker) and marker.has_meta("boss_marker"):marker.global_position=active_boss.global_position
 elif campaign.mode in ["challenge","terror"]:
  challenge_time+=dt;wave_timer-=dt
  if wave_timer<=0:wave_timer=8.0;_spawn_wave()
  if challenge_time>=challenge_duration:
   _set_state("challenge_done")
   if hud:
    var title:=local("CHALLENGE CLEARED","اكتمل التحدي");var body:=local("Score: %d"%challenge_score,"النتيجة: %d"%challenge_score)
    if hud.has_method("show_notice"):hud.show_notice(title,body,local("RETURN TO TITLE","العودة للقائمة"),"chapter_begin")
    else:hud.show_chapter(0,title,body)
 # A fall is impossible on normal ground, but recover cleanly on geometry regressions.
 if is_instance_valid(world) and world._sector in [6,8] and player.global_position.y<-1.25 and player.invincible_left<=0:
  player.take_damage(20.0,player.global_position);_notice("Tidal hazard · Stay on the deck","خطر المد · ابق على السطح")
 if player.global_position.y < -8.0:player.take_damage(player.health+1,player.global_position)
 survey_route.age(dt)
 hud_timer-=dt
 if hud_timer<=0:
  hud_timer=0.075;_refresh_hud()

func _spawn_wave()->void:
 var enemies:=0
 for e in get_tree().get_nodes_in_group("enemy"):
  if live.is_ancestor_of(e):enemies+=1
 if enemies>=8:return
 var options:Array=sector_data.get("enemy_positions",[])
 var valid:Array[Vector3]=[]
 for pos:Vector3 in options:
  if pos.distance_to(player.global_position)>11:valid.append(pos)
 if valid.is_empty():return
 _spawn_enemy(["patrol","erased","beast"][random.randi_range(0,2)],valid[random.randi_range(0,valid.size()-1)])

func _refresh_hud()->void:
 if hud==null:return
 var mission:Dictionary=campaign.mission()
 var interaction:=_nearest_interaction()
 var prompt:=""
 if interaction!=null:
  if interaction==exit_marker:prompt=local("Enter extraction","ادخل بوابة العبور")
  elif interaction==nora:prompt=local("Talk with Nora","تحدث مع نورا")
  elif interaction.has_meta("forge_id"):prompt=local("Verify crossing","تحقق من المعبر") if bool(interaction.get_meta("forge_survey",false)) else local("Aim and use Lattice Forge","صوّب واستعمل نسج الشبكة")
  elif interaction.has_meta("prism_receiver"):prompt=local("Verify receiver","تحقق من المستقبل") if world.prism_system.solved else local("Link the prisms first","اربط المناشير أولاً")
  elif interaction.has_meta("inertia_station"):prompt=local("Aim · Anchor when aligned","صوّب · ثبّت عند المحاذاة")
  elif interaction.has_meta("field_record_id"):prompt=local("Read afterword","اقرأ سجل ما بعد الرد") if bool(interaction.get_meta("epilogue",false)) else local("Read field record","اقرأ السجل الميداني")
  elif interaction.has_meta("echo_id"):prompt=local("Recover memory","استعد الذاكرة")
  elif bool(interaction.get_meta("relay_locked",false)):
   if str(interaction.get_meta("relay_mode"))=="resonance":
    var spec:Dictionary=RESONANCE[int(interaction.get_meta("relay_index"))];prompt=local(spec.hint,spec.hint_ar)
   else:prompt=local("COMPRESS to thaw","ضغط لإذابة الجليد") if str(interaction.get_meta("relay_mode"))=="frozen" else local("Restore relay %02d first"%(campaign.progress+1),"فعّل المرحّل %02d أولاً"%(campaign.progress+1))
  elif interaction.has_meta("thread_attuned") and not bool(interaction.get_meta("thread_attuned",false)):prompt=local("Aim and use Echo Thread","صوّب واستعمل خيط الصدى")
  else:prompt=local("Activate relay","فعّل المرحّل")
 var active_title:=campaign.localized(mission,"title","ar")
 var objective:=campaign.localized(mission,"objective","objective_ar")
 if mission_complete:objective=local("Reach extraction","بلغ بوابة العبور")
 if campaign.mode!="story":
  active_title=local("Free roam" if campaign.mode in ["free","afterlight_free","harbor_free","meridian_free","expedition"] else ("%d-second challenge"%int(challenge_duration)),"استكشاف حر" if campaign.mode in ["free","afterlight_free","harbor_free","meridian_free","expedition"] else ("تحدي %d ثانية"%int(challenge_duration)))
  objective=local("Survive · %02ds"%maxi(0,int(challenge_duration-challenge_time)),"اصمد · %02d ث"%maxi(0,int(challenge_duration-challenge_time))) if campaign.mode in ["challenge","terror"] else local("Explore and salvage","استكشف واجمع الخردة")
 var index:int=int(mission.sector) if campaign.mode=="story" else (expedition_sector if campaign.mode=="expedition" else (7 if campaign.mode=="meridian_free" else (6 if campaign.mode=="harbor_free" else (5 if campaign.mode=="afterlight_free" else (3 if campaign.mode=="terror" else (0 if campaign.mode=="challenge" else 1))))))
 var progress_done:int=campaign.progress if campaign.mode=="story" else challenge_score
 var progress_total:int=int(mission.goal) if campaign.mode=="story" else 0
 if campaign.mode=="expedition":
  var recovered:Dictionary=campaign.expedition_stat(expedition_sector)
  progress_done=int(recovered.get("recovered",0));progress_total=int(recovered.get("total",0))
  active_title=local("Expedition","رحلة استكشاف")
  objective=local("Archive complete · Explore freely","اكتمل الأرشيف · استكشف بحرية") if progress_done==progress_total else local("Recover missed records","استعد السجلات الفائتة")
 var boss_hp:=0.0;var boss_name:="";var boss_max:=1.0
 if is_instance_valid(active_boss):
  boss_hp=float(active_boss.health);boss_max=maxf(1.0,float(active_boss.max_health));boss_name=_enemy_label(active_boss)
  if str(active_boss.get("attack_style"))=="sweep" and active_boss.state in [2,3]:
   boss_name+=local(" · TIDAL SWEEP"," · مسح المد")
  if str(active_boss.get("attack_style"))=="ringwave" and active_boss.state in [2,3]:
   boss_name+=local(" · RINGWAVE"," · موجة حلقية")
  if str(active_boss.get("attack_style"))=="piston" and active_boss.state in [2,3]:
   boss_name+=local(" · PISTON LANE"," · مسار المكبس")
  var guard:=str(active_boss.get("guard_status"))
  match guard:
   "meridian_ward":boss_name += local(" · PRISM WARD"," · حاجز المنشور")
   "inertia_ward":boss_name += local(" · INERTIA WARD"," · حاجز القصور")
   "orison_ward":boss_name+=local(" · LISTENING WARD"," · حاجز الاستماع")
   "template_ward":boss_name+=local(" · TEMPLATE WARD"," · حاجز القالب")
   "resonant_shell":boss_name += local(" · VERIFICATION SHELL"," · قشرة التحقق")
   "memory_barrier":boss_name += local(" · BARRIER"," · حاجز")
   "frontal_bulwark":boss_name += local(" · FRONT ARMOR"," · درع أمامي")
   "counter_warning","counter_guard":boss_name += local(" · PARRY"," · صدّ")
   "exposed":boss_name += local(" · EXPOSED"," · مكشوف")
 var target_name:="";var target_hp:=0.0;var target_max:=1.0
 var r:Dictionary=_ray(player.camera.global_position,player.camera.global_position-player.camera.global_basis.z*32)
 var aimed:Variant=r.get("collider")
 if is_instance_valid(aimed) and aimed is Node3D and _optical_target_readable(aimed):
  if aimed.is_in_group("enemy"):
   target_name=_enemy_label(aimed)+local(" · ECHO"," · صدى") if float(aimed.echo_exposed_left)>0 else _enemy_label(aimed)
   target_hp=float(aimed.health);target_max=float(aimed.max_health)
  elif aimed.is_in_group("destructible"):
   target_name=local("Roof lock","قفل السقف") if bool(aimed.get_meta("story_support",false)) else local("Salvage","خردة")
   target_hp=float(aimed.get_meta("hp",1));target_max=float(aimed.get_meta("max_hp",1))
 var display_cd:Dictionary=cooldowns.duplicate();display_cd["attack"]=maxf(float(cooldowns.get(selected_power,0.0)),power_switch_left);display_cd["sprint"]=sprint_left;display_cd["flight"]=player.flight_cooldown
 var guidance:=_orison_guidance()
 if not mission_complete and not guidance.is_empty():objective=guidance.objective
 var waypoint:=_navigation_target(guidance);_direction_waypoint=waypoint;var bearing:=0.0;var waypoint_distance:=-1.0;var nav_label:=""
 survey_mode="signal"
 if waypoint!=null:
  var goal:Vector3=waypoint.global_position
  var offset:Vector3=goal-player.global_position;waypoint_distance=Vector2(offset.x,offset.z).length()
  direction_aim=goal
  nav_label=local("EXTRACTION","بوابة العبور") if mission_complete else str(waypoint.get_meta("navigation_label",local("SIGNAL","إشارة")))
  # Authored receiver/bridge/station guidance remains authoritative. In the
  # five original sectors the suit checks local path clearance and support.
  if guidance.is_empty() and (index<=4 or str(mission.get("task",""))=="relay") and waypoint!=active_boss:
   direction_aim=survey_route.resolve(player.get_world_3d().direct_space_state,player.global_position,goal,waypoint.get_instance_id(),[player.get_rid()]);survey_mode=survey_route.mode
   if survey_mode=="detour":nav_label=local("TRACE · BYPASS","مسار · التفاف")
   elif survey_mode=="blocked":nav_label=local("SIGNAL · BLOCKED","إشارة · مسدود")
  bearing=IndustrialTools.bearing(player.global_position,direction_aim,player.camera.global_basis)
 else:survey_route.clear()
 hud.update_hud({"selected_power":selected_power,"power_switch_left":power_switch_left,"flight_active":player.flight_left>0,"flight_allowed":player.flight_allowed,"power_count":PowerCatalog.available(campaign.chapter,not campaign.orison_decision.is_empty()).size(),"target_name":target_name,"target_hp":target_hp,"target_max_hp":target_max,"held_scrap":is_instance_valid(held_debris),"lamp_available":lamp_available,"lamp_on":lamp_on,"radio_speaker":radio_speaker if radio_time>0 else "","radio_line":radio_line if radio_time>0 else "","radio_remaining":radio_time,"radio_total":radio_total,"lore_count":campaign.echoes.size()+campaign.field_records.size(),"waypoint_bearing":bearing,"waypoint_distance":waypoint_distance,"waypoint_label":nav_label,"hp":player.health,"max_hp":player.max_health,"energy":player.energy,"max_energy":player.max_energy,"scrap":campaign.scrap,"chapter":campaign.chapter+1,"chapter_title":active_title,"objective":objective,"objective_done":progress_done,"objective_total":progress_total,"prompt":prompt,"sector":Campaign.SECTORS_AR[index] if campaign.language=="ar" else Campaign.SECTORS[index],"cooldowns":display_cd,"cooldown_max":BASE_CD,"boss_hp":boss_hp,"boss_max_hp":boss_max,"boss_name":boss_name,"status":hp_notice if notice_time>0 else "","thread_progress":thread_elapsed/THREAD_DURATION,"inertia_pending":inertia_pending_left,"foldframe_compact":player.foldframe!=null and player.foldframe.compact(),"foldframe_transition":player.foldframe!=null and player.foldframe.transitioning(),"foldframe_remaining":player.foldframe.remaining if player.foldframe!=null else 0.0,"counterpart_state":counterpart.state if counterpart!=null else "idle","counterpart_inside":counterpart._inside(player.global_position) if counterpart!=null else false,"counterpart_progress":(counterpart.elapsed/6.0 if counterpart.state=="recording" else counterpart.play_time/maxf(.05,float(counterpart.points.size()-1)*.05)) if counterpart!=null else 0.0,"unlocks":{"counterpart":_counterpart_available(),"foldframe":player.foldframe!=null,"inertia":_inertia_unlocked(),"prism":_prism_unlocked(),"forge":_forge_unlocked(),"thread":_thread_unlocked(),"pulse":campaign.chapter>=2,"shield":campaign.chapter>=4,"slow":campaign.chapter>=7,"plasma":campaign.chapter>=8,"meteor":not campaign.orison_decision.is_empty()},"camera":player.camera_mode,"camera_yaw":player.yaw,"camera_transition":player.camera_transition,"shield":player.shield_left>0})

func _enemy_label(enemy:Node3D)->String:
 if campaign.language!="ar":return str(enemy.display_name)
 return str({"patrol":"حارس الهيكل","beast":"وحش القضبان","erased":"الممسوح","rust":"قفل الصدأ","silence":"قفل الصمت","zero":"النسخة صفر","captain":"القبطان","witness":"الشاهد","tidewarden":"حارس المد","cartographer":"رسام الخرائط","gyrekeeper":"حارس الدوامة","palimpsest":"حارس الطروس","orisonwarden":"المستمع"}.get(str(enemy.kind),enemy.display_name))

func _orison_guidance()->Dictionary:
 if campaign.mode!="story" or not is_instance_valid(orison_nav_guide) or counterpart==null or not is_instance_valid(world) or not is_instance_valid(world.orison_system) or not is_instance_valid(player):return {}
 var system=world.orison_system
 var final:bool=system.has_signal("ward_opened")
 var room:Dictionary;var lifting:=false;var opened:=false
 if final:
  if system.ward_passed:return {}
  room={"start":OrisonFinal.START,"a":OrisonFinal.CYAN,"b":OrisonFinal.IVORY,"crossing":Vector3(0,.015,-2.2)}
  lifting=system.ward_released and not system.door_shapes[0].disabled;opened=system.ward_released
 else:
  var index:int=system.crossed_count
  if index>=Orison.ROOMS.size():return {}
  # The constant authored geometry is not modified.
  room=Orison.ROOMS[index].duplicate()
  room["crossing"]=Vector3(0,.015,float(room.z)-6.8)
  opened=system.opened[index];lifting=opened and not system.door_shapes[index].disabled
 var pos:Vector3=player.global_position
 return OrisonGuidance.resolve(pos,counterpart._inside(pos),counterpart.state,room,opened,lifting,campaign.language=="ar")

func _navigation_target(cached_guidance:Variant=null)->Node3D:
 if is_instance_valid(exit_marker):return exit_marker
 var guidance:Dictionary=cached_guidance if cached_guidance is Dictionary else _orison_guidance()
 if not guidance.is_empty():
  if orison_nav_guide.global_position!=guidance.at:orison_nav_guide.global_position=guidance.at
  if orison_nav_guide.get_meta("navigation_label","")!=guidance.label:orison_nav_guide.set_meta("navigation_label",guidance.label)
  return orison_nav_guide
 if is_instance_valid(active_boss):
  if active_boss.kind=="orisonwarden" and active_boss.guarded:
   for m in mission_markers:
    if is_instance_valid(m) and m.has_meta("orison_ward") and not m.completed:return m
  if active_boss.kind=="palimpsest" and active_boss.guarded:
   var target:Node3D
   var nearest:=INF
   for m in mission_markers:
    if is_instance_valid(m) and m.has_meta("foundry_console") and not m.completed:
     var d:float=player.global_position.distance_squared_to(m.global_position)
     if d<nearest:nearest=d;target=m
   if is_instance_valid(target):return target
  if active_boss.kind=="gyrekeeper" and active_boss.guarded and is_instance_valid(world.inertia_system):
   return world.inertia_system.stations.get("ward")
  if active_boss.kind=="cartographer" and active_boss.guarded and is_instance_valid(world.prism_system) and world.prism_system.can_turn("ward"):
   return world.prism_system.station("ward")
  return active_boss
 if campaign.mode=="story" and campaign.mission().task=="prism" and is_instance_valid(world.prism_system) and not world.prism_system.solved:
  var segments:Array=world.prism_system.route_segments
  if not segments.is_empty():
   var tail:Dictionary=segments.back()
   var id:=str(tail.get("from",""))
   if world.prism_system.stations.has(str(tail.get("to",""))) and bool(tail.get("clear",false)):id=str(tail.to)
   if world.prism_system.stations.has(id):return world.prism_system.station(id)
  return world.prism_system.station("a")
 var nearest:Node3D=null;var distance:=INF
 for m:Node3D in mission_markers:
  if is_instance_valid(m) and not m.completed:
   if bool(m.get_meta("relay_locked",false)) and str(m.get_meta("relay_mode",""))=="sequence":continue
   var d:float=player.global_position.distance_squared_to(m.global_position)
   if d<distance:distance=d;nearest=m
 for m in demolition_markers.values():
  if is_instance_valid(m) and not m.completed:
   var d:float=player.global_position.distance_squared_to(m.global_position)
   if d<distance:distance=d;nearest=m
 if nearest==null and campaign.mode=="story" and campaign.mission().task=="kill":
  for e in get_tree().get_nodes_in_group("enemy"):
   if live.is_ancestor_of(e):
    var d:float=player.global_position.distance_squared_to(e.global_position)
    if d<distance:distance=d;nearest=e
 return nearest

func _unhandled_input(event:InputEvent)->void:
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE:
   if state=="checkpoint_error":_checkpoint_back()
   elif state=="checkpoint_read_error":_menu()
   elif state=="settings_error":_settings_error_back()
   elif state=="cinematic":_finish_cinematic()
   elif state=="play":_action("pause")
   elif state=="archive":_action("archive_back")
   elif state=="synthesis":_action("synthesis_back")
   elif state=="synthesis_trace":_action("synthesis_trace_back")
   elif state in ["pause","shop"]:_action("resume")
   elif state=="settings":_action("settings_back")
   elif state=="expeditions":_action("expeditions_back")
   elif state=="menu" and str(hud.screen)=="developer_stages":_menu()
   return
  if state=="play":
   match event.physical_keycode:
    KEY_Q:_ability("pulse")
    KEY_R:_action("power_next")
    KEY_SPACE:_action("flight")
    KEY_F:_ability("shield")
    KEY_E:_interact()
    KEY_T:_ability("slow")
    KEY_G:_ability("meteor")
    KEY_H:_ability("thread")
    KEY_J:_ability("forge")
    KEY_K:_ability("counterpart" if counterpart!=null else ("foldframe" if player.foldframe!=null else ("inertia" if _inertia_unlocked() else "prism")))
    KEY_V:_action("camera")
    KEY_L:_action("lamp")
    KEY_TAB:_action("shop")
 if state!="play":return
 # Godot can synthesize a mouse event for a touch. Handle the native touch
 # once, not as an additional desktop aim/attack (hybrid panels and tests).
 if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
 if event is InputEventMouseMotion and not touch_enabled and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  if ignore_first_mouse_delta:ignore_first_mouse_delta=false
  else:player.look(event.relative.limit_length(95.0))
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not touch_enabled:
  attack_hold=event.pressed and not _foldframe_busy() and selected_power=="arc"
  if event.pressed and selected_power!="arc" and not _foldframe_busy():_ability(selected_power)
 if event is InputEventScreenTouch:
  if event.pressed:
   if hud and hud.has_method("owns_pointer") and hud.owns_pointer(event.position):return
   if TouchLayout.move_side(event.position.x,get_viewport().get_visible_rect().size.x,campaign.touch_layout) and move_touch<0:
    move_touch=event.index;move_origin=event.position;move_current=event.position
   elif look_touch<0:look_touch=event.index
  else:
   if event.index==move_touch:
    move_touch=-1;player.touch_move=Vector2.ZERO
    # Read-only debug witness: the actual input event reached gameplay.
    # It lets a native controller wait for release rather than reusing a
    # periodic frame sampled during the hold. No release behavior changes.
    if qa_telemetry:
     var p:Vector3=player.global_position;var v:Vector3=player.velocity
     _qa_event("move_released",{"index":event.index,"canceled":event.canceled,"pos":[p.x,p.y,p.z],"velocity":[v.x,v.y,v.z],"move_touch":move_touch})
   if hud and hud.has_method("set_touch_move"):hud.set_touch_move(player.touch_move)
   if event.index==look_touch:
    look_touch=-1
    if qa_telemetry:_qa_event("look_released",{"index":event.index,"canceled":event.canceled,"yaw":player.yaw,"pitch":player.pitch,"look_touch":look_touch})
 if event is InputEventScreenDrag:
  if event.index==look_touch:player.look((event.relative*1.4).limit_length(90.0))
  elif event.index==move_touch:
   move_current=event.position;player.touch_move=(move_current-move_origin).limit_length(74)/74.0
   if hud and hud.has_method("set_touch_move"):hud.set_touch_move(player.touch_move)

func _process(dt:float)->void:
 if state=="play" and is_instance_valid(player) and is_instance_valid(hud):
  var current_bearing:=NAN
  if is_instance_valid(_direction_waypoint) and not _direction_waypoint.is_queued_for_deletion():
   var aim:Vector3=direction_aim if survey_mode=="detour" else _direction_waypoint.global_position
   var offset:Vector3=aim-player.global_position
   if Vector2(offset.x,offset.z).length_squared()>.000001:current_bearing=IndustrialTools.bearing(player.global_position,aim,player.camera.global_basis)
  hud.update_directional_feedback(player.yaw,current_bearing)
 # An adaptive pixel budget is opt-in through Performance on Android. Do not
 # measure loading, menus, pauses or a camera transition. No resizing UI.
 if OS.has_feature("android") and campaign.graphics=="performance":
  var eligible:bool=state=="play" and is_instance_valid(player) and player.camera_transition>=1.0
  var desired:=adaptive_resolution.tick(Time.get_ticks_usec(),eligible)
  if not is_equal_approx(get_viewport().scaling_3d_scale,desired):
   get_viewport().scaling_3d_scale=desired;_qa_event("adaptive_scale",{"scale":desired})
 if qa_telemetry:_qa_tick(dt)
 if state=="cinematic":_tick_cinematic(dt)
 if _screen_shake>0 and state=="play" and is_instance_valid(player):
  _screen_shake=maxf(0.0,_screen_shake-dt)
  player.camera.h_offset=sin(Time.get_ticks_msec()*0.053)*_screen_shake*0.09
 elif is_instance_valid(player):player.camera.h_offset=0.0
 if state=="challenge_done" and Input.is_physical_key_pressed(KEY_ENTER):_menu()


func _start_cinematic(kind:String)->void:
 cinematic_kind=kind
 cinematic_elapsed=0.0;cinematic_last_caption=-1
 cinematic_duration=(ExpeditionArrival.REDUCED_DURATION if campaign.reduced_motion else ExpeditionArrival.DURATION) if kind in ["expedition_arrival","orison_arrival"] else (12.0 if kind=="opening" else (8.0 if kind in ["afterlight_arrival","harbor_arrival","meridian_arrival","cinder_arrival","foundry_arrival"] else 10.0))
 if kind=="orison_reply":cinematic_duration=OrisonReply.REDUCED_DURATION if campaign.reduced_motion else OrisonReply.DURATION
 cinematic_anchor=player.global_position
 if kind=="finale" and is_instance_valid(exit_marker):cinematic_anchor=exit_marker.global_position
 cinematic_camera=Camera3D.new();cinematic_camera.name="CinematicCamera";cinematic_camera.fov=56;cinematic_camera.near=0.08;cinematic_camera.far=180;live.add_child(cinematic_camera)
 _set_state("cinematic")
 cinematic_camera.current=true
 if player.animation:
  player.animation.process_mode=Node.PROCESS_MODE_ALWAYS
  player._play_clip(["Idle"])
 if kind=="finale":_make_final_signal()
 elif kind=="orison_reply":
  cinematic_fx=OrisonReplyVisual.new();live.add_child(cinematic_fx);cinematic_fx.global_position=OrisonReply.CENTER
  # A real scene camera frames the signal and Saqr, not the first-person hand.
  if is_instance_valid(player.first_person_gear):player.first_person_gear.hide()
  if is_instance_valid(player.avatar):player.avatar.show()
  _play_reply_audio()
 _tick_cinematic(0.0)

## A short original non-musical communications cue runs on this always-active
## root, not the paused gameplay sound pool. The Cues slider still owns volume.
func _play_reply_audio()->void:
 _stop_reply_audio(false)
 var path:="res://assets/audio/orison_reply_quiet.wav" if campaign.orison_decision=="quiet_interval" else "res://assets/audio/orison_reply_public.wav"
 var stream:=load(path) as AudioStream
 if stream==null:return
 reply_audio=AudioStreamPlayer.new();reply_audio.name="ReplyCinematicAudio"
 reply_audio.process_mode=Node.PROCESS_MODE_ALWAYS
 reply_audio.bus=&"Cues";reply_audio.volume_db=-11.0
 reply_audio.stream=stream;add_child(reply_audio);reply_audio.play()
 _qa_event("reply_audio_started",{"choice":campaign.orison_decision})

func _stop_reply_audio(fade:bool)->void:
 if not is_instance_valid(reply_audio):reply_audio=null;return
 var voice:=reply_audio;reply_audio=null
 if fade and voice.playing and not voice.stream_paused:
  var transition:=voice.create_tween();transition.tween_property(voice,"volume_db",-60.0,.16)
  transition.tween_callback(func():
   if is_instance_valid(voice):voice.stop();voice.stream=null;voice.queue_free())
 else:
  voice.stop();voice.stream=null;voice.queue_free()

func _make_final_signal()->void:
 cinematic_fx=Node3D.new();live.add_child(cinematic_fx);cinematic_fx.global_position=cinematic_anchor
 var awakened:bool=campaign.ending=="awaken"
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color("#9fe9d0") if awakened else Color("#e95545");m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=2.0
 for i in range(3):
  var shape:=TorusMesh.new();shape.inner_radius=1.55+float(i)*0.42;shape.outer_radius=1.61+float(i)*0.42;shape.rings=32;shape.ring_segments=8
  var n:=MeshInstance3D.new();n.mesh=shape;n.material_override=m;n.position.y=0.15+float(i)*0.2;cinematic_fx.add_child(n)
 if awakened:
  var shape:=CylinderMesh.new();shape.height=24.0;shape.top_radius=0.06;shape.bottom_radius=0.15;shape.radial_segments=8
  var n:=MeshInstance3D.new();n.mesh=shape;n.material_override=m;n.position.y=12.0;cinematic_fx.add_child(n)
 var light:=OmniLight3D.new();light.light_color=m.albedo_color;light.light_energy=1.4;light.omni_range=12;light.position.y=1.4;cinematic_fx.add_child(light)

func _tick_cinematic(dt:float)->void:
 if not is_instance_valid(cinematic_camera):return
 cinematic_elapsed=minf(cinematic_duration,cinematic_elapsed+dt)
 var t:=clampf(cinematic_elapsed/cinematic_duration,0.0,1.0)
 var at:=cinematic_anchor
 var eye:Vector3
 var look:Vector3
 var caption:=""
 var index:=mini(3,int(t*4))
 if cinematic_kind=="orison_reply":
  var reply:=OrisonReply.pose(campaign.orison_decision,t,campaign.reduced_motion)
  cinematic_camera.global_transform=reply.transform;cinematic_camera.fov=reply.fov
  if is_instance_valid(cinematic_fx):cinematic_fx.call("set_presentation",campaign.orison_decision,t,campaign.reduced_motion)
  if hud:hud.show_cinematic(OrisonReply.caption(campaign.orison_decision,campaign.language,t),t,true,OrisonReply.title(campaign.language))
  if index!=cinematic_last_caption:cinematic_last_caption=index
  if cinematic_elapsed>=cinematic_duration:_finish_cinematic()
  return
 if cinematic_kind=="orison_arrival":
  var opening:=ExpeditionArrival.pose(10,at,player.camera.global_transform,t,campaign.reduced_motion)
  cinematic_camera.global_transform=opening.transform;cinematic_camera.fov=lerpf(58.0,player.camera.fov,float(opening.blend))
  var title:=local("ORISON ARRAY // ARC VII","مصفوفة أوريسون // القوس السابع")
  var words:=local("A REPLY WITHOUT A LISTENER","رد بلا مستمع") if t<.5 else local("TWO SIGNATURES · ONE WITNESS","توقيعان · شاهد واحد")
  if hud:hud.show_cinematic(words,t,true,title)
  if cinematic_elapsed>=cinematic_duration:_finish_cinematic()
  return
 if cinematic_kind=="expedition_arrival":
  var shot:=ExpeditionArrival.pose(expedition_sector,at,player.camera.global_transform,t,campaign.reduced_motion)
  cinematic_camera.global_transform=shot.transform
  cinematic_camera.fov=lerpf(58.0,player.camera.fov,float(shot.blend))
  var title:String=Campaign.SECTORS_AR[expedition_sector] if campaign.language=="ar" else Campaign.SECTORS[expedition_sector]
  if hud:hud.show_cinematic(ExpeditionArrival.caption(expedition_sector,campaign.language,t),t,true,title)
  if cinematic_elapsed>=cinematic_duration:_finish_cinematic()
  return
 if cinematic_kind=="opening":
  # Three physically placed cameras in the actual first sector, not prerendered video.
  if t<0.40:
   var a:=smoothstep(0.0,0.40,t)
   eye=at+Vector3(3.4,3.8,1.5).lerp(Vector3(1.5,2.2,-3.2),a)
   look=at+Vector3(0,2.6,-19.0).lerp(Vector3(0,1.2,0),a)
  elif t<0.75:
   var a:=smoothstep(0.40,0.75,t)
   eye=at+Vector3(1.5,2.2,-3.2).lerp(Vector3(-1.35,1.55,-2.35),a)
   look=at+Vector3(0,1.2,0)
  else:
   var a:=smoothstep(0.75,1.0,t)
   eye=at+Vector3(-1.35,1.55,-2.35).lerp(Vector3(-1.9,1.9,-3.3),a)
   look=at+Vector3(0,1.18,0)
  var text_en:=["ASTERION // DORMANT SIGNAL","ATTEMPT 11 TERMINATED","MEMORY PURGE COMPLETE","UNAUTHORIZED OVERRIDE · INITIATE 12"]
  var text_ar:=["أستيريون // إشارة خامدة","أُنهيت المحاولة ١١","اكتمل محو الذاكرة","تجاوز غير مصرح به · ابدأ ١٢"]
  caption=text_ar[index] if campaign.language=="ar" else text_en[index]
 elif cinematic_kind=="foundry_arrival":
  var a:=smoothstep(0.0,1.0,t)
  if campaign.reduced_motion:a=0.0
  eye=at+Vector3(7.6,9.2,-1.1).lerp(Vector3(-2.8,2.8,-3.7),a)
  look=Vector3(-15,3.3,18).lerp(at+Vector3(0,1.2,0),a)
  var en:=["ASTERION // REPAIR AUTHORITY","ALL DEVIATIONS ARE DAMAGE","ITERATION FOUNDRY · ARC VI","CHOOSE YOUR OWN FORM"]
  var ar:=["أستيريون // سلطة الإصلاح","كل اختلاف يُعد ضرراً","مسبك التكرار · القوس السادس","اختر شكلك بنفسك"]
  caption=ar[index] if campaign.language=="ar" else en[index]
 elif cinematic_kind=="cinder_arrival":
  var a:=smoothstep(0.0,1.0,t)
  eye=at+Vector3(6.5,10.5,-1.2).lerp(Vector3(-2.5,3.3,-4.0),a)
  look=Vector3(0,4,-40).lerp(Vector3(-4.25,1.6,18.2),a)
  var en:=["ASTERION // CONSERVATION ENGINE","OUTPUT IS NOT PERSONHOOD","CINDER GYRE · ARC V","WAIT FOR THE SAFE CROSSING"]
  var ar:=["أستيريون // محرك الحفظ","الإنتاج ليس الهوية","دوامة الجمر · القوس الخامس","انتظر العبور الآمن"]
  caption=ar[index] if campaign.language=="ar" else en[index]
 elif cinematic_kind=="meridian_arrival":
  var a:=smoothstep(0.0,1.0,t)
  eye=at+Vector3(5.8,13.0,3.4).lerp(Vector3(-2.4,3.8,-3.2),a)
  look=Vector3(0,4,-38).lerp(Vector3(-18,1.9,20),a)
  var en:=["MERIDIAN // UNREVIEWED DRAFT","A MAP DOES NOT ISSUE AN ORDER","MERIDIAN VAULT · ARC IV","FOLLOW THE CONTINUOUS SIGNAL"]
  var ar:=["الزوال // مسودة غير مراجعة","الخريطة لا تصدر أمراً","خزانة الزوال · القوس الرابع","اتبع الإشارة المتصلة"]
  caption=ar[index] if campaign.language=="ar" else en[index]
 elif cinematic_kind in ["afterlight_arrival","harbor_arrival"]:
  # Authored scene camera uses actual terrain and architecture. No pre-rendered
  # movie or external assets. Branch captions retain the previous decisions.
  var a:=smoothstep(0.0,1.0,t)
  var basin:=cinematic_kind=="afterlight_arrival"
  if basin:
   eye=at+Vector3(4.8,10.0,6.4).lerp(Vector3(-3.8,3.2,-4.4),a)
   look=Vector3(-23,4.9,22).lerp(Vector3(-12,2.2,28),a)
   var en:=["ASTERION // SURVEY TRANSMISSION","COORDINATES MATCH THE OLD SIGNAL","ECHOLIGHT BASIN · ARC II","THE VALLEY REMEMBERS"]
   var ar:=["أستيريون // إرسال المسح","تتطابق الإحداثيات مع الإشارة القديمة","حوض صدى الضوء · القوس الثاني","يتذكر الوادي"]
   caption=ar[index] if campaign.language=="ar" else en[index]
  else:
   eye=at+Vector3(8.5,13.5,5.5).lerp(Vector3(1.8,4.2,-4.0),a)
   look=Vector3(0,3.0,-22).lerp(Vector3(-17,1.3,18),a)
   var en:=["THE WITNESS COORDINATES","AN INDUSTRY BELOW THE TIDE","FOLDED HARBOR · ARC III","REPAIR PERMIT ACCEPTED"]
   var ar:=["إحداثيات الشاهد","صناعة تحت المد","المرفأ المطوي · القوس الثالث","قُبل تصريح الإصلاح"]
   caption=ar[index] if campaign.language=="ar" else en[index]
 else:
  var a:=smoothstep(0.0,1.0,t)
  eye=at+Vector3(4.0,2.4,7.0).lerp(Vector3(-4.5,5.2,9.0),a)
  look=at+Vector3(0,1.2,-4.0).lerp(Vector3(0,6.5,-12.0),a)
  if campaign.ending=="awaken":
   var text_en:=["COMMAND SEAL BROKEN","WAKE PROTOCOL ACTIVE","PASSENGER SEQUENCE · SIGNAL DETECTED","REPLY: WE REMEMBER YOU"]
   var text_ar:=["انكسر ختم القيادة","بروتوكول الإيقاظ نشط","تتابع الركاب · رُصدت إشارة","الرد: نحن نتذكرك"]
   caption=text_ar[index] if campaign.language=="ar" else text_en[index]
  else:
   var text_en:=["CONTAINMENT MAINTAINED","ERASURE LEDGER UNSEALED","BROADCAST · SIGNAL DETECTED","REPLY: SEED 12 RECEIVED"]
   var text_ar:=["الحجر مستمر","فُتح سجل المحو","بث الأدلة · رُصدت إشارة","الرد: تم استلام البذرة ١٢"]
   caption=text_ar[index] if campaign.language=="ar" else text_en[index]
 cinematic_camera.global_position=eye
 if eye.distance_squared_to(look)>0.1:cinematic_camera.look_at(look,Vector3.UP)
 if hud and hud.has_method("show_cinematic"):hud.show_cinematic(caption,t,true)
 if index!=cinematic_last_caption:
  cinematic_last_caption=index
  if fx:fx.sound("radio",cinematic_anchor)
 if cinematic_elapsed>=cinematic_duration:_finish_cinematic()

func _finish_cinematic()->void:
 if state!="cinematic":return
 if player:
  player.camera.current=true
  if player.animation:player.animation.process_mode=Node.PROCESS_MODE_INHERIT
 if is_instance_valid(cinematic_camera):cinematic_camera.queue_free();cinematic_camera=null
 if cinematic_kind=="orison_reply":
  _stop_reply_audio(true)
  if is_instance_valid(cinematic_fx):
   live.remove_child(cinematic_fx);cinematic_fx.queue_free();cinematic_fx=null
  if is_instance_valid(player):player._camera_geometry()
  _show_orison_outcome()
 elif cinematic_kind=="expedition_arrival":
  _set_state("play")
  if hud:hud.show_game()
  _notice("Free exploration · Recover missed records","استكشاف حر · استعد السجلات الفائتة",4.0)
 elif cinematic_kind in ["opening","afterlight_arrival","harbor_arrival","meridian_arrival","cinder_arrival","foundry_arrival","orison_arrival"]:_show_briefing()
 else:_show_afterlight_offer()
 cinematic_kind=""


func _exit_tree()->void:
 _stop_reply_audio(false)
 if is_instance_valid(ambience):ambience.stop();ambience.stream=null

func _system_back()->void:
 _qa_event("system_back",{"state":state,"screen":str(hud.get("screen")) if hud else ""})
 match state:
  "checkpoint_error":_checkpoint_back()
  "checkpoint_read_error":_menu()
  "settings_error":_settings_error_back()
  "play":_action("pause")
  "pause","shop":_action("resume")
  "archive":_action("archive_back")
  "synthesis":_action("synthesis_back")
  "synthesis_trace":_action("synthesis_trace_back")
  "expeditions":_action("expeditions_back")
  "settings":_action("settings_back")
  "cinematic":_finish_cinematic()
  "chapter","ending_done","challenge_done":_action("menu")
  "menu":
   if hud and str(hud.get("screen")) in ["challenge","developer_stages","new_confirm"]:_menu()
   elif hud:
    _set_state("exit_confirm")
    hud.show_exit_confirm()
  "exit_confirm":_menu()
  _:pass

func _notification(what:int)->void:
 if is_instance_valid(reply_audio):
  if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:reply_audio.stream_paused=true
  elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN] and state=="cinematic":reply_audio.stream_paused=false
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_cancel_inertia(false)
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:
  _system_back()
 elif what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and OS.has_feature("mobile") and state=="play":
  _action("pause")

func _qa_cast_contact(phase:String,kind:String,data:Dictionary)->void:
 if not qa_telemetry:return
 var event:=data.duplicate()
 event["phase"]=phase;event["kind"]=kind;event["time_usec"]=Time.get_ticks_usec();event["physics_frame"]=Engine.get_physics_frames()
 _qa_event("cast_contact",event)

var qa_message_sequence:=0
func _qa_event(name:String,data:Dictionary)->void:
 if not qa_telemetry:return
 var started:=Time.get_ticks_usec()
 if name=="action":
  qa_recent_action=str(data.get("action",""));qa_recent_action_usec=started
 var record:=data.duplicate();record["event"]=name;record["ms"]=Time.get_ticks_msec();record["chapter"]=campaign.chapter+1
 var encoded:=JSON.stringify(record)
 if OS.has_feature("android"):
  # Android's native Godot print sink may truncate a long line (observed on API34).
  # Smaller independent lines include an event sequence so the runner only joins
  # complete records, never a stale or interleaved partial record.
  encoded=Marshalls.raw_to_base64(encoded.to_utf8_buffer())
  qa_message_sequence+=1
  const CHUNK_SIZE:=240
  var count:=ceili(float(encoded.length())/CHUNK_SIZE)
  for i in range(count):
   print("SCRAPSTORM_QA_PART %d %d %d "%[qa_message_sequence,i,count],encoded.substr(i*CHUNK_SIZE,CHUNK_SIZE))
 else:print("SCRAPSTORM_QA ",encoded)
 qa_previous_emit_ms=float(Time.get_ticks_usec()-started)*.001
 qa_previous_emit_event=name

func _qa_tick(dt:float)->void:
 var now:=Time.get_ticks_usec()
 # A camera/profile/resolution transition is not a steady-state frame.
 var stable:bool=state=="play" and is_instance_valid(player) and player.camera_transition>=1.0
 var key:=""
 if stable:key="%d|%s|%s|%.3f"%[campaign.chapter,player.camera_mode,campaign.graphics,get_viewport().scaling_3d_scale]
 if key!=qa_measurement_key:
  qa_intervals.clear();qa_hitch_witnesses.clear();qa_last_frame_usec=0;qa_measurement_key=key;qa_measurement_epoch+=1
 if qa_last_frame_usec>0 and stable:
  var interval:=float(now-qa_last_frame_usec)*0.001
  if interval>0:qa_intervals.append(interval)
  if interval>100.0:
   qa_hitch_witnesses.append({"interval_ms":snappedf(interval,.01),"measurement_key":key,"chapter":campaign.chapter+1,"ms":Time.get_ticks_msec(),"last_action":qa_recent_action,"action_age_ms":snappedf(float(now-qa_recent_action_usec)*.001,.01) if qa_recent_action_usec>0 else -1.0,"previous_log_event":qa_previous_emit_event,"previous_log_ms":snappedf(qa_previous_emit_ms,.01),"engine_process_ms":snappedf(1000.0*Performance.get_monitor(Performance.TIME_PROCESS),.01),"physics_process_ms":snappedf(1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),.01)})
   if qa_hitch_witnesses.size()>8:qa_hitch_witnesses.pop_front()
  if qa_intervals.size()>120:qa_intervals.pop_front()
 qa_last_frame_usec=now if stable else 0
 qa_clock-=dt
 if qa_clock>0 or hud==null:return
 qa_clock=1.0
 var viewport:=get_viewport().get_visible_rect().size
 var has_player:=is_instance_valid(player)
 var positions:Vector3=player.global_position if has_player else Vector3.ZERO
 var target:=_navigation_target() if state=="play" else null
 var goal:=[] if target==null else [target.global_position.x,target.global_position.y,target.global_position.z]
 var sorted:=qa_intervals.duplicate();sorted.sort()
 var metrics:Dictionary={}
 if not sorted.is_empty():
  metrics={"samples":sorted.size(),"p50_ms":snappedf(sorted[int(sorted.size()/2.0)],.01),"over_100_ms":sorted.filter(func(v):return v>100.0).size(),"p95_ms":snappedf(sorted[mini(sorted.size()-1,int(ceil(sorted.size()*.95))-1)],0.01),"p99_ms":snappedf(sorted[mini(sorted.size()-1,int(ceil(sorted.size()*.99))-1)],0.01),"max_ms":snappedf(sorted.back(),0.01),"fps":Engine.get_frames_per_second(),"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}
 # Engine monitor values are separate from wall-clock intervals; neither is
 # a GPU-exclusive timer on OpenGL. Keep raw measurements, not inferred GPU FPS.
 if not sorted.is_empty():
  metrics["recent_hitches"]=qa_hitch_witnesses.duplicate(true)
  metrics["measurement_epoch"]=qa_measurement_epoch
  metrics["measurement_key"]=qa_measurement_key
  metrics["engine_frame_ms"]=snappedf(1000.0*Performance.get_monitor(Performance.TIME_PROCESS),.01)
  metrics["physics_step_ms"]=snappedf(1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),.01)
  metrics["render_scale"]=get_viewport().scaling_3d_scale
  metrics["nodes"]=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
  metrics["active_physics_objects"]=int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
 var safe:Rect2=hud.get("_safe_rect")
 var buttons:Array=[]
 var nodes:Variant=hud.get("_buttons")
 if nodes is Array:
  for b in nodes:
   if not is_instance_valid(b) or not b.is_visible_in_tree():continue
   var pos:Vector2=b.get_global_transform_with_canvas()* (b.size*.5)
   buttons.append({"a":str(b.get_meta("action_name","")),"v":b.get_meta("action_value") if b.has_meta("action_value") else null,"x":snappedf(pos.x,.1),"y":snappedf(pos.y,.1),"d":b.disabled})
 var goal_mode:="" if target==null else str(target.get_meta("relay_mode",""))
 var camera_pos:Vector3=player.camera.global_position if has_player else Vector3.ZERO
 var threat:Array=[]
 var threat_distance:=INF
 if state=="play" and has_player:
  for enemy in get_tree().get_nodes_in_group("enemy"):
   if not is_instance_valid(enemy) or not live.is_ancestor_of(enemy) or enemy.health<=0.0:continue
   var d:float=positions.distance_to(enemy.global_position)
   if d<threat_distance:
    threat_distance=d
    var ep:Vector3=enemy.global_position;threat=[ep.x,ep.y+float(enemy.get("_profile").get("height",1.7))*.55,ep.z,enemy.health]
 var goal_center:Array=[]
 if target!=null and (target.has_meta("thread_attuned") or target.has_meta("forge_id")):
  var center:Vector3=_thread_center(target) if target.has_meta("thread_attuned") else target.global_position+Vector3.UP*1.26
  goal_center=[center.x,center.y,center.z]
 # Read-only native QA witness; _qa_tick is never called in release builds.
 var inertia_state:Dictionary={}
 if is_instance_valid(world) and is_instance_valid(world.inertia_system):
  var system=world.inertia_system
  var stations:Dictionary={}
  for id:String in system.bridges:
   var at:Vector3=system.target_position(id)
   stations[id]={"phase":float(system.bridges[id].phase),"aligned":system.aligned(id),"target":[at.x,at.y,at.z],"crossed":system.crossed(id)}
  inertia_state={"held":system.held_id,"pending":inertia_pending_id,"pending_left":inertia_pending_left,"hold_left":system.hold_left,"stations":stations}
 _qa_event("frame",{"lamp_on":lamp_on,"optical_blackout":is_instance_valid(deep_blackout) and deep_blackout.visible,"anchor_assist":campaign.anchor_assist,"inertia_state":inertia_state,"goal_forge":str(target.get_meta("forge_id","")) if target!=null else "","forge_survey":bool(target.get_meta("forge_survey",false)) if target!=null else false,"camera_pos":[camera_pos.x,camera_pos.y,camera_pos.z],"goal_center":goal_center,"nearest_threat":threat,"shield_left":player.shield_left if has_player else 0.0,"goal_mode":goal_mode,"goal_locked":bool(target.get_meta("relay_locked",false)) if target!=null else false,"goal_attuned":bool(target.get_meta("thread_attuned",false)) if target!=null else false,"thread_active":is_instance_valid(thread_target),"state":state,"screen":str(hud.get("screen")),"mode":campaign.mode,"lang":campaign.language,"viewport":[viewport.x,viewport.y],"safe_rect":[safe.position.x,safe.position.y,safe.size.x,safe.size.y],"pos":[positions.x,positions.y,positions.z],"goal":goal,"yaw":player.yaw if has_player else 0.0,"pitch":player.pitch if has_player else 0.0,"camera":player.camera_mode if has_player else campaign.camera_mode,"blend":player.camera_blend if has_player else (0.0 if campaign.camera_mode=="fpp" else 1.0),"hp":player.health if has_player else 0.0,"energy":player.energy if has_player else 0.0,"move_touch":move_touch,"look_touch":look_touch,"touch_move":[player.touch_move.x,player.touch_move.y] if has_player else [],"velocity":[player.velocity.x,player.velocity.y,player.velocity.z] if has_player else [],"engine_frames_drawn":Engine.get_frames_drawn(),"world_loaded":has_loaded,"graphics":campaign.graphics,"scale_3d":get_viewport().scaling_3d_scale,"scrap":campaign.scrap,"progress":campaign.progress,"metrics":metrics,"buttons":buttons})

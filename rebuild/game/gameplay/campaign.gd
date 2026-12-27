extends RefCounted
## Data-driven progression. Old Java saves are never read or overwritten.
const SECTORS := ["Iron City", "Rust Desert", "Frost Garden", "The Deep", "Edge of the Ship", "Echolight Basin"]
const SECTORS_AR := ["المدينة الحديدية", "صحراء الصدأ", "حديقة الجليد", "الأعماق", "حافة السفينة", "حوض صدى الضوء"]
const BASE_LAST_CHAPTER := 9
const AFTERLIGHT_FIRST := 10
const AFTERLIGHT_LAST := 11
const CHAPTERS := [
 {"title":"Signal 12","ar":"الإشارة ١٢","sector":0,"task":"demolish","goal":3,"body":"You awaken alone in Asterion's salvage district. Your serial number reads 12; the previous eleven records have been erased. An unauthorized signal points to three roof-lock pylons. Break the seal and discover what the dome hides.","body_ar":"تستيقظ وحيداً في حي الخردة بأستيريون. رقمك التسلسلي ١٢، والسجلات الإحدى عشرة السابقة ممسوحة. تقودك إشارة مجهولة إلى ثلاث دعامات لقفل السقف. اكسر الختم واكتشف ما تخفيه القبة.","objective":"Break the three marked roof locks","objective_ar":"حطّم أقفال السقف الثلاثة المحددة"},
 {"title":"Unscheduled Dawn","ar":"فجر خارج الجدول","sector":0,"task":"relay","relay_mode":"sequence","goal":3,"body":"The roof opens onto a manufactured sky. The custodians activate an emergency reset. Restore the three sky relays before they erase the evidence.","body_ar":"ينفتح السقف على سماء مصطنعة. يفعّل الحراس إعادة ضبط طارئة. أعد تشغيل مرحلات السماء الثلاثة قبل محو الأدلة.","objective":"Restore the sky relays in order","objective_ar":"أعد تشغيل مرحلات السماء بالترتيب"},
 {"title":"The Rust Directive","ar":"أمر الصدأ","sector":1,"task":"boss","goal":1,"boss":"rust","body":"The foundry guardian recognizes your identity before you introduce yourself. It holds the next black-box fragment. Circle its armored front; its recovery leaves a vulnerable opening.","body_ar":"يتعرف حارس المسبك على هويتك قبل أن تنطق بها. يحمل شظية الصندوق الأسود التالية. التف حول درعه الأمامي واستغل لحظة تعافيه.","objective":"Defeat the Rust Lock","objective_ar":"اهزم قفل الصدأ"},
 {"title":"The Erasure Ledger","ar":"سجل المحو","sector":1,"task":"relay","relay_mode":"archive","goal":3,"body":"Zez, a derelict service drone, decodes a maintenance log. Eleven versions of you entered this district. Each discovered the same forbidden coordinates. Recover the records before they vanish again.","body_ar":"يفك زيز، درون صيانة مهجور، شفرة سجل قديم. دخلت إحدى عشرة نسخة منك هذا الحي، واكتشفت جميعها إحداثيات ممنوعة. استعد السجلات قبل أن تختفي مجدداً.","objective":"Recover the three erased records","objective_ar":"استعد السجلات الثلاثة الممسوحة"},
 {"title":"Cold Manifest","ar":"قائمة الركاب المتجمدة","sector":2,"task":"relay","relay_mode":"frozen","goal":3,"body":"Beneath Frost Garden, thousands of capsules are still powered. The city is not simply a city. Activate the conduits to read the passenger manifest and the last known destination.","body_ar":"أسفل حديقة الجليد، ما زالت آلاف الحجرات تعمل. المدينة ليست مدينة عادية. فعّل القنوات لقراءة قائمة الركاب والوجهة الأخيرة.","objective":"Pulse the ice, restore the conduits","objective_ar":"أذب الجليد بالنبضة وفعّل القنوات"},
 {"title":"Echo Bodies","ar":"أجساد الصدى","sector":3,"task":"kill","goal":5,"body":"The erased versions weren't deleted. They were abandoned in the pressure tunnels, trapped in damaged bodies. Their broken memories recognize you as an intruder. Fight through the archive and learn what happened.","body_ar":"لم تُحذف النسخ الممسوحة، بل تُركت في أنفاق الضغط داخل أجساد تالفة. تتعرف ذكرياتها المحطمة عليك كدخيل. اعبر الأرشيف واعرف ما حدث.","objective":"Overcome five Erased guardians","objective_ar":"تغلّب على خمسة حراس ممسوحين"},
 {"title":"Blackout Protocol","ar":"بروتوكول الإظلام","sector":2,"task":"survive","goal":40,"body":"Asterion initiates total containment. The lights fail and every guardian converges. Keep moving while Zez decrypts the sealed transport channel.","body_ar":"تفعّل أستيريون الاحتواء الشامل. تنطفئ الأضواء وتتجمع الحراس. استمر في الحركة بينما يفك زيز شفرة قناة النقل المغلقة.","objective":"Survive the containment assault","objective_ar":"اصمد أمام هجوم الاحتواء"},
 {"title":"The Silent Archive","ar":"الأرشيف الصامت","sector":3,"task":"boss","goal":1,"boss":"silence","body":"Silence guards the orders that erased your past. Its memory barrier weakens after each sweep. Expose the orders and follow the signal to the hull's edge.","body_ar":"يحرس الصمت الأوامر التي محت ماضيك. يضعف حاجز ذاكرته بعد كل هجوم كاسح. اكشف الأوامر واتبع الإشارة إلى حافة الهيكل.","objective":"Defeat the Silent Lock","objective_ar":"اهزم قفل الصمت"},
 {"title":"Iteration Zero","ar":"النسخة صفر","sector":4,"task":"boss","goal":1,"boss":"zero","body":"The first version of Saqr blocks the final bridge. He isn't a clone without purpose: he authored the initial quarantine. His memory is the missing key. Break his adaptive guard; recover what he chose to hide.","body_ar":"تسد النسخة الأولى من صقر الجسر الأخير. ليس نسخة بلا هدف؛ بل واضع الحجر الأصلي. ذاكرته هي المفتاح المفقود. تجاوز دفاعه المتكيف واستعد ما اختار إخفاءه.","objective":"Overcome Iteration Zero","objective_ar":"تغلّب على النسخة صفر"},
 {"title":"Captain's Override","ar":"أمر القبطان الأخير","sector":4,"task":"boss","goal":1,"boss":"captain","body":"Asterion is an ark. It reached a habitable planet, but an unidentified signal arrived first. The Captain erased every attempt to open quarantine. Reach the handover console: awaken the passengers, or preserve containment while broadcasting the recovered truth.","body_ar":"أستيريون سفينة نجاة. بلغت كوكباً صالحاً للحياة، لكن إشارة مجهولة سبقتها. محا القبطان كل محاولة لرفع الحجر. بلغ وحدة القيادة: أيقظ الركاب، أو حافظ على الاحتواء وأرسل الحقيقة المستعادة.","objective":"Defeat the Captain, then decide","objective_ar":"اهزم القبطان ثم اتخذ القرار"},
 {"title":"The Three Signatures","ar":"البصمات الثلاث","sector":5,"task":"relay","relay_mode":"resonance","goal":3,"body":"Asterion receives a reply from the valley beneath its hull. Three ancient instruments record the consequences of a choice, not its words. Tune the instruments, then weave their witness records with your new Echo Thread.","body_ar":"تتلقى أستيريون رداً من الوادي أسفل هيكلها. تسجل ثلاث آلات قديمة نتائج القرار لا كلماته. اضبط الآلات ثم انسج سجلاتها بقدرتك الجديدة، خيط الصدى.","objective":"Recover three distinct witness signatures","objective_ar":"استعد بصمات الشهود الثلاث المختلفة"},
 {"title":"The First Witness","ar":"الشاهد الأول","sector":5,"task":"boss","goal":1,"boss":"witness","body":"The records prove a physical imprint older than the ark's launch. At the sanctuary, a guardian tests whether Saqr can distinguish protection from obedience. Survive its verification and choose how much truth to release.","body_ar":"تثبت السجلات وجود أثر مادي أقدم من إطلاق السفينة. في المزار يختبر حارس قدرة صقر على التمييز بين الحماية والطاعة. اجتز اختباره وقرر مقدار الحقيقة التي ستكشفها.","objective":"Defeat the Witness, then decide","objective_ar":"اهزم الشاهد ثم اتخذ القرار"}
]
## Short actionable field tips separate the task from the narrative.
const FIRST_TOUCH_TIP := ["Left thumb: move · drag right: look · aim at a gold lock and hold STRIKE.","الإبهام الأيسر للحركة · اسحب يميناً للنظر · صوّب نحو قفل ذهبي واضغط مطولاً على اضرب."]
const FIRST_DESKTOP_TIP := ["WASD to move · mouse to aim · hold left click on a gold lock.","استخدم WASD للحركة · الفأرة للتصويب · اضغط مطولاً على القفل الذهبي بزر الفأرة الأيسر."]
const FIELD_TIPS := [
 ["Aim at the marked roof locks.","صوّب نحو أقفال السقف المحددة."],
 ["Activate the numbered relays in order; the next one unlocks.","فعّل المرحّلات المرقمة بالترتيب؛ سينفتح المرحّل التالي."],
 ["Wait for Rust to recover, then attack its flank.","انتظر تعافي الصدأ ثم هاجم جانبه."],
 ["Approach an archive record and activate it.","اقترب من سجل الأرشيف وفعّله."],
 ["Send a Pulse near the frozen conduit, then activate it.","أرسل نبضة قرب القناة المتجمدة ثم فعّلها."],
 ["Read the attack warning; dodge, shield and counter.","راقب إشارة الهجوم؛ تفادَ واضرب واستعمل الدرع."],
 ["Keep moving and save enough charge for your shield.","استمر في الحركة واحتفظ بشحنة كافية للدرع."],
 ["Attack when the memory barrier is down.","هاجم حين ينخفض حاجز الذاكرة."],
 ["Vary your attack angle; Zero learns repeated strikes.","غيّر زاوية الهجوم؛ النسخة صفر تتعلم الضربات المتكررة."],
 ["Watch the Captain's attack tells, then choose the ark's fate.","انتبه لإشارات هجوم القبطان ثم قرر مصير السفينة."],
 ["Tune with Pulse, Magnet or Shield. Aim Echo Thread to weave; activate.","اضبط الجهاز بالنبضة أو المغناطيس أو الدرع. صوّب خيط الصدى ثم فعّل."],
 ["Avoid the verification wave. Strike during the exposed recovery.","تفادَ موجة التحقق. اضرب في فترة التعافي المكشوفة."]
]
const UPGRADES := {
 "armor":{"title":"Titanium lattice","ar":"هيكل تيتانيوم","description":"+20 maximum integrity","desc_ar":"٢٠ نقطة إضافية للسلامة","cost":18,"limit":3},
 "conductor":{"title":"Arc conductor","ar":"موصل الشرارة","description":"+15% arc damage / level","desc_ar":"زيادة ضرر الشرارة ١٥٪","cost":20,"limit":3},
 "shield":{"title":"Aegis capacitor","ar":"مكثف الدرع","description":"Longer shield duration","desc_ar":"مدة أطول للدرع","cost":22,"limit":3},
 "cannon":{"title":"Pulse resonator","ar":"مرنان النبضة","description":"Greater pulse radius and damage","desc_ar":"نبضة أقوى وأوسع","cost":22,"limit":3},
 "chronometer":{"title":"Chronometer","ar":"مقياس الزمن","description":"Unlock temporal dilation","desc_ar":"يفتح إبطاء الزمن","cost":28,"limit":1},
 "meteor":{"title":"Falling Star","ar":"النجمة الساقطة","description":"Unlock orbital strike","desc_ar":"يفتح ضربة النجم","cost":35,"limit":1},
 "battery":{"title":"Ion reservoir","ar":"خزان الأيونات","description":"+15 charge and faster recovery","desc_ar":"١٥ شحنة إضافية وتعاف أسرع","cost":19,"limit":3},
 "repair":{"title":"Recovery weave","ar":"نسيج الإصلاح","description":"Repair integrity at restored relays","desc_ar":"إصلاح الهيكل عند تنشيط المرحلات","cost":17,"limit":3},
 "collector":{"title":"Salvage field","ar":"مجال الخردة","description":"+3m magnetic collection radius","desc_ar":"٣ أمتار إضافية لجذب الخردة","cost":18,"limit":3}
}
const SAVE_VERSION := 1
const SAVE := "user://scrapstorm-rebuild-v1.json"
const SETTINGS := "user://scrapstorm-rebuild-settings-v1.json"
var chapter := 0
var progress := 0
var scrap := 0
var upgrades: Dictionary = {}
var echoes: Dictionary = {}
var language := "en"
var difficulty := 1
var camera_mode := "fpp"
var graphics := "balanced"
var sensitivity := "normal"
var volume := 100
var haptics := true
var ending := ""
var afterlight_decision := ""
var has_checkpoint := false
var mode := "story"
var elapsed := 0.0

func restart() -> void:
 chapter = 0
 progress = 0
 scrap = 0
 upgrades.clear();echoes.clear()
 ending = ""
 afterlight_decision = ""
 has_checkpoint = true
 mode = "story"
 elapsed = 0

func mission() -> Dictionary:
 return CHAPTERS[clampi(chapter, 0, CHAPTERS.size()-1)]

func record(event:String, amount:int=1) -> bool:
 if mode != "story" or (chapter<=BASE_LAST_CHAPTER and not ending.is_empty()) or not afterlight_decision.is_empty() or amount <= 0 or progress >= int(mission().goal) or event != String(mission().task):
  return false
 progress = mini(int(mission().goal),progress+amount)
 return true

func add_scrap(amount:int) -> void:
 scrap = clampi(scrap+maxi(amount,0),0,999999)

func ready_to_advance() -> bool:
 return progress >= int(mission().goal)

func advance() -> bool:
 if mode!="story" or not ready_to_advance() or chapter==BASE_LAST_CHAPTER or chapter >= CHAPTERS.size()-1:
  return false
 chapter += 1
 progress = 0
 elapsed = 0
 return true

func begin_afterlight()->bool:
 if mode!="story" or chapter!=BASE_LAST_CHAPTER or ending not in ["awaken","wait"] or not afterlight_decision.is_empty():return false
 chapter=AFTERLIGHT_FIRST;progress=0;elapsed=0
 return true

func choose_archive(decision:String)->bool:
 if mode!="story" or chapter!=AFTERLIGHT_LAST or not ready_to_advance() or not afterlight_decision.is_empty() or decision not in ["transmit","preserve"]:return false
 afterlight_decision=decision
 return true

func shop_items() -> Array:
 var result := []
 for key in UPGRADES:
  var d:Dictionary=UPGRADES[key].duplicate()
  var level:int=int(upgrades.get(key,0))
  d.id = key
  d.level = level
  d.cost = int(d.cost) * (level+1)
  d.title = d.ar if language=="ar" else d.title
  d.description = d.desc_ar if language=="ar" else d.description
  result.append(d)
 return result

func buy(key:String) -> bool:
 if not UPGRADES.has(key):
  return false
 var d:Dictionary = UPGRADES[key]
 var level:int = int(upgrades.get(key,0))
 var price:int = int(d.cost)*(level+1)
 if level>=int(d.limit) or price>scrap:
  return false
 scrap -= price
 upgrades[key]=level+1
 return true

func discover_echo(id:String)->bool:
 if mode!="story" or id.is_empty() or echoes.has(id):return false
 echoes[id]=true
 add_scrap(7)
 return true

func localized(record:Dictionary,en_key:String,ar_key:String) -> String:
 return String(record.get(ar_key,record.get(en_key,""))) if language=="ar" else String(record.get(en_key,""))

func snapshot() -> Dictionary:
 return {"version":SAVE_VERSION,"chapter":chapter,"scrap":scrap,"upgrades":upgrades.duplicate(),"echoes":echoes.duplicate(),"language":language,"difficulty":difficulty,"camera":camera_mode,"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"haptics":haptics,"ending":ending,"afterlight_decision":afterlight_decision,"has_checkpoint":has_checkpoint}

func _integer(value:Variant,lower:int,upper:int,fallback:int)->int:
 if value is int or value is float:
  var n:=float(value)
  if is_finite(n):return int(clampf(n,float(lower),float(upper)))
 return fallback

func _parse_file(path:String)->Variant:
 if not FileAccess.file_exists(path):return null
 var file:=FileAccess.open(path,FileAccess.READ)
 if file==null:return null
 var size:=file.get_length()
 if size<2 or size>65536:file.close();return null
 var json:=JSON.new()
 var code:=json.parse(file.get_as_text());file.close()
 return json.data if code==OK else null

func _valid_snapshot(data:Variant)->bool:
 if not (data is Dictionary and _integer(data.get("version",0),0,100,0)==SAVE_VERSION and data.has("upgrades") and data.upgrades is Dictionary):return false
 var idx:=_integer(data.get("chapter",-1),-100,100,-1)
 if idx<0 or idx>=CHAPTERS.size():return false
 if idx>=AFTERLIGHT_FIRST and data.get("ending","") not in ["awaken","wait"]:return false
 var decision:Variant=data.get("afterlight_decision","")
 if decision not in ["","transmit","preserve"]:return false
 return decision=="" or idx==AFTERLIGHT_LAST

func restore(data:Dictionary) -> bool:
 if not _valid_snapshot(data):return false
 var idx:int=_integer(data.chapter,0,CHAPTERS.size()-1,0)
 var candidate:Dictionary={}
 for key in data.upgrades:
  if UPGRADES.has(key):
   candidate[key]=_integer(data.upgrades[key],0,int(UPGRADES[key].limit),0)
 chapter=idx; scrap=_integer(data.get("scrap",0),0,999999,0); upgrades=candidate
 language="ar" if data.get("language","en")=="ar" else "en"
 difficulty=_integer(data.get("difficulty",1),0,2,1)
 camera_mode="tpp" if data.get("camera","fpp")=="tpp" else "fpp"
 _restore_runtime_preferences(data)
 ending=str(data.get("ending","")) if data.get("ending","") in ["awaken","wait"] else ""
 afterlight_decision=str(data.get("afterlight_decision",""))
 has_checkpoint=bool(data.get("has_checkpoint",false)) if data.get("has_checkpoint",false) is bool else false
 echoes.clear();var read_echoes:Variant=data.get("echoes",{})
 if read_echoes is Dictionary:
  for key in read_echoes:
   if str(key) in ["0:signal","1:signal","2:signal","3:signal","4:signal","5:signal"] and read_echoes[key]==true:echoes[str(key)]=true
 progress=0; elapsed=0; mode="story"
 return true

## Shared staged commit for checkpoint and preferences. The last valid primary
## is copied to a separately staged backup before either stable file changes.
## No interrupted or invalid primary is ever promoted to the recovery backup.
func _save_verified(path:String,payload:Dictionary,validator:Callable)->bool:
 var tmp:=path+".pending"
 var serialized:=JSON.stringify(payload)
 var f:=FileAccess.open(tmp,FileAccess.WRITE)
 if f==null:return false
 f.store_string(serialized)
 f.flush()
 var written_ok:=f.get_error()==OK
 f.close()
 if not written_ok or FileAccess.get_file_as_string(tmp)!=serialized or not validator.call(_parse_file(tmp)):return false
 var full:=ProjectSettings.globalize_path(path)
 if FileAccess.file_exists(path) and validator.call(_parse_file(path)):
  var backup_stage:=path+".previous.pending"
  var backup_full:=ProjectSettings.globalize_path(path+".previous")
  var stage_full:=ProjectSettings.globalize_path(backup_stage)
  if DirAccess.copy_absolute(full,stage_full)!=OK:return false
  if FileAccess.get_sha256(path)!=FileAccess.get_sha256(backup_stage) or not validator.call(_parse_file(backup_stage)):return false
  if DirAccess.rename_absolute(stage_full,backup_full)!=OK:return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),full)==OK

func save_at(path:String=SAVE) -> bool:
 return _save_verified(path,snapshot(),_valid_snapshot)

func load_at(path:String=SAVE) -> bool:
 for p in [path,path+".previous"]:
  var parsed:Variant=_parse_file(p)
  if parsed is Dictionary and restore(parsed):return true
 return false

func _settings_snapshot()->Dictionary:
 return {"version":SAVE_VERSION,"language":language,"difficulty":difficulty,"camera":camera_mode,"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"haptics":haptics}

func _valid_settings(data:Variant)->bool:
 return data is Dictionary and _integer(data.get("version",0),0,100,0)==SAVE_VERSION

func save_settings(path:String=SETTINGS)->bool:
 return _save_verified(path,_settings_snapshot(),_valid_settings)

func load_settings(path:String=SETTINGS)->bool:
 for p in [path,path+".previous"]:
  var data:Variant=_parse_file(p)
  if not _valid_settings(data):continue
  language="ar" if data.get("language","en")=="ar" else "en"
  camera_mode="tpp" if data.get("camera","fpp")=="tpp" else "fpp"
  difficulty=_integer(data.get("difficulty",1),0,2,1)
  _restore_runtime_preferences(data)
  return true
 return false

func _restore_runtime_preferences(data:Dictionary)->void:
 graphics=str(data.get("graphics","balanced")) if str(data.get("graphics","balanced")) in ["performance","balanced","quality"] else "balanced"
 sensitivity=str(data.get("sensitivity","normal")) if str(data.get("sensitivity","normal")) in ["low","normal","high"] else "normal"
 var pv:Variant=data.get("volume",100)
 volume=_integer(pv,0,100,100)
 haptics=bool(data.get("haptics",true)) if data.get("haptics",true) is bool else true

func runtime_preferences()->Dictionary:
 return {"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"haptics":haptics}

extends RefCounted
## Data-driven progression. Old Java saves are never read or overwritten.
const TouchLayout=preload("res://gameplay/touch_layout.gd")
const FieldRecords=preload("res://gameplay/field_record_catalog.gd")
const SECTORS := ["Iron City", "Rust Desert", "Frost Garden", "The Deep", "Edge of the Ship", "Echolight Basin","Folded Harbor","Meridian Vault","Cinder Gyre","Iteration Foundry","Orison Array"]
const SECTORS_AR := ["المدينة الحديدية", "صحراء الصدأ", "حديقة الجليد", "الأعماق", "حافة السفينة", "حوض صدى الضوء","المرفأ المطوي","خزانة الزوال","دوامة الجمر","مسبك التكرار","مصفوفة أوريسون"]
const BASE_LAST_CHAPTER := 9
const AFTERLIGHT_FIRST := 10
const AFTERLIGHT_LAST := 11
const HARBOR_FIRST:=12
const HARBOR_LAST:=13
const MERIDIAN_FIRST:=14
const MERIDIAN_LAST:=15
const CINDER_FIRST:=16
const CINDER_LAST:=17
const FOUNDRY_FIRST:=18
const FOUNDRY_LAST:=19
const ORISON_FIRST:=20
const ORISON_LAST:=21
const CHAPTERS := [
 {"title":"Signal 12","ar":"الإشارة ١٢","sector":0,"task":"demolish","goal":3,"body":"You awaken alone in Asterion's salvage district. Your serial number reads 12; the previous eleven records have been erased. An unauthorized signal points to three roof-lock pylons. Break the seal and discover what the dome hides.","body_ar":"تستيقظ وحيداً في حي الخردة بأستيريون. رقمك التسلسلي ١٢، والسجلات الإحدى عشرة السابقة ممسوحة. تقودك إشارة مجهولة إلى ثلاث دعامات لقفل السقف. اكسر الختم واكتشف ما تخفيه القبة.","objective":"Break the three marked roof locks","objective_ar":"حطّم أقفال السقف الثلاثة المحددة"},
 {"title":"Unscheduled Dawn","ar":"فجر خارج الجدول","sector":0,"task":"relay","relay_mode":"sequence","goal":3,"body":"The roof opens onto a manufactured sky. The custodians activate an emergency reset. Restore the three sky relays before they erase the evidence.","body_ar":"ينفتح السقف على سماء مصطنعة. يفعّل الحراس إعادة ضبط طارئة. أعد تشغيل مرحلات السماء الثلاثة قبل محو الأدلة.","objective":"Restore the sky relays in order","objective_ar":"أعد تشغيل مرحلات السماء بالترتيب"},
 {"title":"The Rust Directive","ar":"أمر الصدأ","sector":1,"task":"boss","goal":1,"boss":"rust","body":"The foundry guardian recognizes your identity before you introduce yourself. It holds the next black-box fragment. Circle its armored front; its recovery leaves a vulnerable opening.","body_ar":"يتعرف حارس المسبك على هويتك قبل أن تنطق بها. يحمل شظية الصندوق الأسود التالية. التف حول درعه الأمامي واستغل لحظة تعافيه.","objective":"Defeat the Rust Lock","objective_ar":"اهزم قفل الصدأ"},
 {"title":"The Erasure Ledger","ar":"سجل المحو","sector":1,"task":"relay","relay_mode":"archive","goal":3,"body":"Zez, a derelict service drone, decodes a maintenance log. Eleven versions of you entered this district. Each discovered the same forbidden coordinates. Recover the records before they vanish again.","body_ar":"يفك زيز، درون صيانة مهجور، شفرة سجل قديم. دخلت إحدى عشرة نسخة منك هذا الحي، واكتشفت جميعها إحداثيات ممنوعة. استعد السجلات قبل أن تختفي مجدداً.","objective":"Recover the three erased records","objective_ar":"استعد السجلات الثلاثة الممسوحة"},
 {"title":"Cold Manifest","ar":"قائمة الركاب المتجمدة","sector":2,"task":"relay","relay_mode":"frozen","goal":3,"body":"Beneath Frost Garden, thousands of capsules are still powered. The city is not simply a city. Activate the conduits to read the passenger manifest and the last known destination.","body_ar":"أسفل حديقة الجليد، ما زالت آلاف الحجرات تعمل. المدينة ليست مدينة عادية. فعّل القنوات لقراءة قائمة الركاب والوجهة الأخيرة.","objective":"Thaw the ice with COMPRESS and restore conduits","objective_ar":"أذب الجليد بزر الضغط وفعّل القنوات"},
 {"title":"Echo Bodies","ar":"أجساد الصدى","sector":3,"task":"kill","goal":5,"body":"The erased versions weren't deleted. They were abandoned in the pressure tunnels, trapped in damaged bodies. Their broken memories recognize you as an intruder. Fight through the archive and learn what happened.","body_ar":"لم تُحذف النسخ الممسوحة، بل تُركت في أنفاق الضغط داخل أجساد تالفة. تتعرف ذكرياتها المحطمة عليك كدخيل. اعبر الأرشيف واعرف ما حدث.","objective":"Overcome five Erased guardians","objective_ar":"تغلّب على خمسة حراس ممسوحين"},
 {"title":"Blackout Protocol","ar":"بروتوكول الإظلام","sector":2,"task":"survive","goal":40,"body":"Asterion initiates total containment. The lights fail and every guardian converges. Keep moving while Zez decrypts the sealed transport channel.","body_ar":"تفعّل أستيريون الاحتواء الشامل. تنطفئ الأضواء وتتجمع الحراس. استمر في الحركة بينما يفك زيز شفرة قناة النقل المغلقة.","objective":"Survive the containment assault","objective_ar":"اصمد أمام هجوم الاحتواء"},
 {"title":"The Silent Archive","ar":"الأرشيف الصامت","sector":3,"task":"boss","goal":1,"boss":"silence","body":"Silence guards the orders that erased your past. Its memory barrier weakens after each sweep. Expose the orders and follow the signal to the hull's edge.","body_ar":"يحرس الصمت الأوامر التي محت ماضيك. يضعف حاجز ذاكرته بعد كل هجوم كاسح. اكشف الأوامر واتبع الإشارة إلى حافة الهيكل.","objective":"Defeat the Silent Lock","objective_ar":"اهزم قفل الصمت"},
 {"title":"Iteration Zero","ar":"النسخة صفر","sector":4,"task":"boss","goal":1,"boss":"zero","body":"The first version of Saqr blocks the final bridge. He isn't a clone without purpose: he authored the initial quarantine. His memory is the missing key. Break his adaptive guard; recover what he chose to hide.","body_ar":"تسد النسخة الأولى من صقر الجسر الأخير. ليس نسخة بلا هدف؛ بل واضع الحجر الأصلي. ذاكرته هي المفتاح المفقود. تجاوز دفاعه المتكيف واستعد ما اختار إخفاءه.","objective":"Overcome Iteration Zero","objective_ar":"تغلّب على النسخة صفر"},
 {"title":"Captain's Override","ar":"أمر القبطان الأخير","sector":4,"task":"boss","goal":1,"boss":"captain","body":"Asterion is an ark. It reached a habitable planet, but an unidentified signal arrived first. The Captain erased every attempt to open quarantine. Reach the handover console: awaken the passengers, or preserve containment while broadcasting the recovered truth.","body_ar":"أستيريون سفينة نجاة. بلغت كوكباً صالحاً للحياة، لكن إشارة مجهولة سبقتها. محا القبطان كل محاولة لرفع الحجر. بلغ وحدة القيادة: أيقظ الركاب، أو حافظ على الاحتواء وأرسل الحقيقة المستعادة.","objective":"Defeat the Captain, then decide","objective_ar":"اهزم القبطان ثم اتخذ القرار"},
 {"title":"The Three Signatures","ar":"البصمات الثلاث","sector":5,"task":"relay","relay_mode":"resonance","goal":3,"body":"Asterion receives a reply from the valley beneath its hull. Three ancient instruments record the consequences of a choice, not its words. Tune the instruments, then weave their witness records with your new Echo Thread.","body_ar":"تتلقى أستيريون رداً من الوادي أسفل هيكلها. تسجل ثلاث آلات قديمة نتائج القرار لا كلماته. اضبط الآلات ثم انسج سجلاتها بقدرتك الجديدة، خيط الصدى.","objective":"Recover three distinct witness signatures","objective_ar":"استعد بصمات الشهود الثلاث المختلفة"},
 {"title":"The First Witness","ar":"الشاهد الأول","sector":5,"task":"boss","goal":1,"boss":"witness","body":"The records prove a physical imprint older than the ark's launch. At the sanctuary, a guardian tests whether Saqr can distinguish protection from obedience. Survive its verification and choose how much truth to release.","body_ar":"تثبت السجلات وجود أثر مادي أقدم من إطلاق السفينة. في المزار يختبر حارس قدرة صقر على التمييز بين الحماية والطاعة. اجتز اختباره وقرر مقدار الحقيقة التي ستكشفها.","objective":"Defeat the Witness, then decide","objective_ar":"اهزم الشاهد ثم اتخذ القرار"},
 {"title":"The Broken Harbor","ar":"المرفأ المكسور","sector":6,"task":"forge","goal":2,"body":"Beyond the basin lies a harbor whose gates recognize Saqr as an engineering credential. Two flooded channels divide the abandoned terraces. Use Lattice Forge at the illuminated sockets, cross the rebuilt spans and verify the old ledger.","body_ar":"وراء الحوض مرفأ تتعرف بواباته على صقر كتصريح هندسي. تقسم قناتان مغمورتان المصاطب المهجورة. استعمل نسج الشبكة عند المقابس المضيئة، واعبر الجسرين المستعادين وتحقق من السجل.","objective":"Forge and verify two real crossings","objective_ar":"أعد بناء معبرين وتحقق منهما"},
 {"title":"A Debt in the Flood","ar":"دين في الطوفان","sector":6,"task":"boss","goal":1,"boss":"tidewarden","body":"The maintenance authority calls the evacuated people an accounting error. The Tide Warden holds the final admission ledger. Watch the amber sweep warning; reconstruct physical cover at marked sockets. Recover the choice that stranded the harbor.","body_ar":"تسمّي سلطة الصيانة السكان الذين أُجلوا خطأ محاسبياً. يحتفظ حارس المد بالسجل النهائي. راقب إنذار المسح الكهرماني وانسج غطاءً مادياً عند المقابس المحددة. استعد القرار الذي ترك المرفأ عالقاً.","objective":"Defeat the Tide Warden and open the ledger","objective_ar":"اهزم حارس المد وافتح السجل"},
 {"title":"The Unanswered Meridian","ar":"خط الزوال بلا جواب","sector":7,"task":"prism","goal":1,"body":"The harbor ledger contains a map drawn before its own evacuation was proposed. Its archive misread a possible future as an order. Use your new Prism Link to turn three optical junctions, follow the continuous signal and reach the receiver.","body_ar":"يحوي سجل المرفأ خريطة رُسمت قبل اقتراح الإجلاء. قرأ الأرشيف مستقبلاً محتملاً كأنه أمر. استعمل قدرتك الجديدة رابط المنشور لتدوير ثلاث وصلات ضوئية، واتبع الإشارة المتصلة حتى المستقبل.","objective":"Complete the signal route and verify receiver","objective_ar":"أكمل مسار الإشارة وتحقق من المستقبل"},
 {"title":"The Last Reply","ar":"الرد الأخير","sector":7,"task":"boss","goal":1,"boss":"cartographer","body":"The Cartographer maintained one authorised future by deleting alternatives. Its ward can be redirected temporarily with Prism Link. Survive the moving ringwaves, recover the draft maps and decide whether the next generation should see every route or keep one corridor beyond the archive.","body_ar":"حافظ رسام الخرائط على مستقبل مصرح به عبر حذف البدائل. يمكن إعادة توجيه حاجزه مؤقتاً برابط المنشور. تفادَ الحلقات المتحركة، واستعد خرائط المسودات، ثم قرر هل يرى الجيل التالي كل الطرق أم يبقى ممر خارج سلطة الأرشيف.","objective":"Defeat the Cartographer, then decide","objective_ar":"اهزم رسام الخرائط ثم اتخذ القرار"},
 {"title":"The Burden of Motion","ar":"عبء الحركة","sector":8,"task":"anchor","goal":2,"body":"The published or sheltered maps lead to Asterion’s hidden energy foundry. Its quotas keep the machinery moving even when the crossings are unsafe. Use a new Inertia Anchor at each marked station when the deck aligns. Traverse both physical trenches and reach the engine.","body_ar":"تقود خرائط الزوال إلى مسبك الطاقة المخفي في أستيريون. تجبر الحصص الآلات على الحركة حتى حين يصبح العبور خطراً. استخدم مرساة القصور عند كل محطة حين يتحاذى السطح المتحرك. اعبر الخندقين الحقيقيين وبلغ المحرك.","objective":"Anchor both moving decks and cross","objective_ar":"ثبّت السطحين المتحركين واعبر"},
 {"title":"A Share of the Fire","ar":"نصيب من النار","sector":8,"task":"boss","goal":1,"boss":"gyrekeeper","body":"The Gyre Keeper enforced a schedule which excluded every unregistered shift. Its shield actuator is a moving load, not a command. Hold it at alignment, survive the alternating strikes and recover the engine allocation records.","body_ar":"فرض حارس الدوامة جدولاً يستبعد كل وردية غير مسجلة. مشغّل درعه حمولة متحركة لا أمر. ثبّته عند المحاذاة وتفادَ الضربات المتبادلة واستعد سجلات توزيع طاقة المحرك.", "objective":"Defeat the Gyre Keeper","objective_ar":"اهزم حارس الدوامة"},
 {"title":"The Eighteenth Chassis","ar":"الهيكل الثامن عشر","sector":9,"task":"foldframe","goal":3,"body":"Asterion’s isolated repair foundry treats every deviation from its template as damage. A discarded service frame still remembers a different shape. Activate Foldframe to lower your chassis, traverse the three real maintenance ducts and reach the template archive. Stand only where there is clearance.","body_ar":"يعدّ مسبك الإصلاح المعزول في أستيريون كل اختلاف عن قالبه ضرراً. لا يزال هيكل خدمة مهمل يتذكر شكلاً آخر. فعّل الهيكل المطوي لخفض قامتك، واعبر قنوات الخدمة الثلاث الحقيقية حتى أرشيف القوالب. قف فقط حيث توجد مساحة كافية.","objective":"Fold and traverse all three maintenance ducts","objective_ar":"اطوِ الهيكل واعبر قنوات الصيانة الثلاث"},
 {"title":"The Form That Refused","ar":"الشكل الذي رفض الأمر","sector":9,"task":"boss","goal":1,"boss":"palimpsest","body":"The Palimpsest was trained to treat difference as malfunction. Its maintenance memory contains eleven erased versions of Saqr and a final rejected template. Read its committed attack tells, defeat it, and decide what the foundry should preserve for those who follow.","body_ar":"دُرّب حارس الطروس على اعتبار الاختلاف خللاً. تحوي ذاكرته إحدى عشرة نسخة ممحوة من صقر وقالباً أخيراً مرفوضاً. راقب إشارات هجماته وتغلب عليه، ثم قرر ما يجب أن يحفظه المسبك للقادمين.","objective":"Defeat the Palimpsest","objective_ar":"اهزم حارس الطروس"},
 {"title":"The Listener Who Was Missing","ar":"المستمع الغائب","sector":10,"task":"counterpart","goal":3,"body":"The templates reveal a sealed station under Asterion’s antenna spine. Its operators worked in pairs, until the registry denied one of them authorization. Record a grounded route to the cyan receiver, leave a trace holding it, then move to the ivory receiver yourself. Three independent seals stand between you and a message nobody heard.","body_ar":"تكشف القوالب محطة مختومة تحت عمود هوائيات أستيريون. كان مشغلوها يعملون في أزواج حتى حرم السجل أحدهم من التصريح. سجّل مسارك على الأرض حتى المستقبل الفيروزي واترك أثراً يفعّله، ثم انتقل بنفسك إلى المستقبل العاجي. تفصل بينك وبين رسالة لم يسمعها أحد ثلاثة أختام مستقلة.","objective":"Replay your trace and release all three seals","objective_ar":"أعد أثر مسارك وافتح الأختام الثلاثة"},
 {"title":"The Reply We Choose","ar":"الرد الذي نختاره","sector":10,"task":"boss","goal":1,"boss":"orisonwarden","body":"The station’s Warden is screening a new observation from beyond the hull. It cannot authorize two unregistered witnesses alone. Use Counterpart to synchronize the paired receivers, survive its announced sweeps, and decide how the crew will hear the reply.","body_ar":"يفحص حارس المحطة رصداً جديداً من خارج الهيكل. لا يستطيع التصريح لشاهدين غير مسجلين بمفرده. استخدم النظير لمزامنة المستقبلين، وتفادَ ضرباته المعلنة، ثم قرر كيف سيسمع الطاقم الرد.","objective":"Open the paired ward and defeat the listener","objective_ar":"افتح الحاجز المزدوج واهزم المستمع"}
]
## Short actionable field tips separate the task from the narrative.
const FIRST_TOUCH_TIP := ["Left thumb: move · drag right: look · aim at a gold lock and hold STRIKE.","الإبهام الأيسر للحركة · اسحب يميناً للنظر · صوّب نحو قفل ذهبي واضغط مطولاً على اضرب."]
const FIRST_DESKTOP_TIP := ["WASD to move · mouse to aim · hold left click on a gold lock.","استخدم WASD للحركة · الفأرة للتصويب · اضغط مطولاً على القفل الذهبي بزر الفأرة الأيسر."]
const FIELD_TIPS := [
 ["Aim at the marked roof locks.","صوّب نحو أقفال السقف المحددة."],
 ["Activate the numbered relays in order; the next one unlocks.","فعّل المرحّلات المرقمة بالترتيب؛ سينفتح المرحّل التالي."],
 ["Wait for Rust to recover, then attack its flank.","انتظر تعافي الصدأ ثم هاجم جانبه."],
 ["Approach an archive record and activate it.","اقترب من سجل الأرشيف وفعّله."],
 ["Use COMPRESS near the frozen conduit, then activate it.","استعمل الضغط قرب القناة المتجمدة ثم فعّلها."],
 ["Watch attack warnings; dodge, DEFLECT and counter.","راقب إشارة الهجوم؛ تفادَ واستعمل العزل ثم اضرب."],
 ["Keep moving and reserve charge for DEFLECT.","استمر في الحركة واحتفظ بشحنة كافية للعزل."],
 ["Attack when the memory barrier is down.","هاجم حين ينخفض حاجز الذاكرة."],
 ["Vary your attack angle; Zero learns repeated strikes.","غيّر زاوية الهجوم؛ النسخة صفر تتعلم الضربات المتكررة."],
 ["Watch the Captain's attack tells, then choose the ark's fate.","انتبه لإشارات هجوم القبطان ثم قرر مصير السفينة."],
 ["Tune using COMPRESS, STRIKE or DEFLECT. Aim Echo Thread to read, then activate.","اضبط الجهاز بالضغط أو الضربة أو العزل. صوّب خيط الصدى للقراءة ثم فعّل."],
 ["Avoid the verification wave. Strike during the exposed recovery.","تفادَ موجة التحقق. اضرب في فترة التعافي المكشوفة."],
 ["Aim Forge at a socket. Wait for the rail to open; cross and verify.","صوّب النسج نحو المقبس. انتظر فتح الحاجز ثم اعبر وتحقق."],
 ["Forge cover at marked sockets; avoid the amber sweep.","انسج غطاءً عند المقابس المحددة؛ تجنب المسح الكهرماني."],
 ["Aim at a prism and use Prism Link to turn it. Follow the lit route.","صوّب نحو المنشور واستعمل رابط المنشور لتدويره. اتبع المسار المضيء."],
 ["Redirect the ward prism. Move across the ringwave after it passes.","أعد توجيه منشور الحاجز. اعبر الحلقة بعد مرورها."],
 ["Wait until the moving deck aligns. Aim at its station and use Inertia Anchor; cross before it releases.","انتظر محاذاة السطح المتحرك. صوّب نحو محطته وثبّته بمرساة القصور ثم اعبر."],
 ["Wait for the shield actuator to align, anchor it, then strike during the opened ward.","انتظر محاذاة مشغّل الدرع وثبّته ثم اضرب حين ينفتح الحاجز."],
 ["Fold to enter the low service duct. Stand only after reaching the other side.","اطوِ الهيكل لدخول قناة الخدمة المنخفضة. قف بعد الوصول إلى الجهة الأخرى."],
 ["Read the direction of the committed sweep. Use cover and strike in recovery.","راقب اتجاه المسح المثبت. احتمِ بالغطاء واضرب خلال التعافي."],
 ["Tap RECORD, walk to the cyan pad, then wait for the six-second recording to end. Tap REPLAY, walk to ivory and hold until the seal opens.","اضغط سجّل، امشِ إلى الحلقة الفيروزية وانتظر انتهاء الثواني الست. اضغط أعد، ثم امشِ إلى العاجية وابق عليها حتى ينفتح الختم."],
 ["Synchronize both receivers to open the ward. Read its tells and take cover.","زامن المستقبلين لفتح الحاجز. راقب إشاراته واحتمِ بالغطاء."]
]
const UPGRADES := {
 "armor":{"title":"Titanium lattice","ar":"هيكل تيتانيوم","description":"+20 maximum integrity","desc_ar":"٢٠ نقطة إضافية للسلامة","cost":18,"limit":3},
 "conductor":{"title":"Arc conductor","ar":"موصل الشرارة","description":"+15% arc damage / level","desc_ar":"زيادة ضرر الشرارة ١٥٪","cost":20,"limit":3},
 "shield":{"title":"Deflector capacitor","ar":"مكثف العزل","description":"Longer DEFLECT duration","desc_ar":"مدة أطول للعزل","cost":22,"limit":3},
 "cannon":{"title":"Compression driver","ar":"مشغّل الضغط","description":"Greater COMPRESS radius and damage","desc_ar":"ضغط أقوى وأوسع","cost":22,"limit":3},
 "chronometer":{"title":"Servo Jammer","ar":"معطّل المحركات","description":"Jam up to three visible machines ahead","desc_ar":"يعطّل ثلاث آلات مرئية أمامك","cost":28,"limit":1},
 "meteor":{"title":"Relay Cascade","ar":"دائرة التتابع","description":"Chain electric charge through three visible conductors","desc_ar":"ينقل الشحنة بين ثلاثة أهداف موصلة مرئية","cost":35,"limit":1},
 "battery":{"title":"Ion reservoir","ar":"خزان الأيونات","description":"+15 charge and faster recovery","desc_ar":"١٥ شحنة إضافية وتعاف أسرع","cost":19,"limit":3},
 "repair":{"title":"Recovery weave","ar":"نسيج الإصلاح","description":"Repair integrity at restored relays","desc_ar":"إصلاح الهيكل عند تنشيط المرحلات","cost":17,"limit":3},
 "collector":{"title":"Recovery reach","ar":"مدى الاسترداد","description":"+0.3m contact pickup reach; no attraction","desc_ar":"زيادة مدى التقاط الموارد ٠٫٣م بلا جذب","cost":18,"limit":3}
}
const SAVE_VERSION := 1
const SAVE := "user://scrapstorm-rebuild-v1.json"
const SETTINGS := "user://scrapstorm-rebuild-settings-v1.json"
const SETTING_CHANGED:="changed"
const SETTING_UNCHANGED:="unchanged"
const SETTING_INVALID:="invalid"
const SETTING_STORAGE_ERROR:="storage_error"
const SETTING_NAMES:=["language","difficulty","camera","graphics","sensitivity","volume","sfx_volume","ambience_volume","cue_volume","haptics","reduced_motion","anchor_assist","reticle","touch_layout"]
var settings_dirty:=false
var chapter := 0
var progress := 0
var scrap := 0
var upgrades: Dictionary = {}
var echoes: Dictionary = {}
var field_records:Dictionary={}
var language := "en"
var difficulty := 1
var camera_mode := "fpp"
var graphics := "balanced"
var sensitivity := "normal"
var volume := 100
var sfx_volume:=100
var ambience_volume:=100
var cue_volume:=100
var touch_layout:=TouchLayout.RIGHT_AIM
var haptics := true
var reduced_motion:=false
var anchor_assist:=false
var reticle_style:="standard"
var ending := ""
var afterlight_decision := ""
var harbor_decision:=""
var meridian_decision:=""
var cinder_decision:=""
var foundry_decision:=""
var orison_decision:=""
var has_checkpoint := false
var mode := "story"
var elapsed := 0.0

func restart() -> void:
 chapter = 0
 progress = 0
 scrap = 0
 upgrades.clear();echoes.clear();field_records.clear()
 ending = ""
 afterlight_decision = ""
 harbor_decision=""
 meridian_decision=""
 cinder_decision=""
 foundry_decision=""
 orison_decision=""
 has_checkpoint = true
 mode = "story"
 elapsed = 0

func mission() -> Dictionary:
 return CHAPTERS[clampi(chapter, 0, CHAPTERS.size()-1)]

func record(event:String, amount:int=1) -> bool:
 if mode != "story" or (chapter<=BASE_LAST_CHAPTER and not ending.is_empty()) or (chapter<=AFTERLIGHT_LAST and not afterlight_decision.is_empty()) or (chapter<=HARBOR_LAST and not harbor_decision.is_empty()) or (chapter<=MERIDIAN_LAST and not meridian_decision.is_empty()) or (chapter<=CINDER_LAST and not cinder_decision.is_empty()) or (chapter<=FOUNDRY_LAST and not foundry_decision.is_empty()) or not orison_decision.is_empty() or amount <= 0 or progress >= int(mission().goal) or event != String(mission().task):
  return false
 progress = mini(int(mission().goal),progress+amount)
 return true

func add_scrap(amount:int) -> void:
 scrap = clampi(scrap+maxi(amount,0),0,999999)

func ready_to_advance() -> bool:
 return progress >= int(mission().goal)

func advance() -> bool:
 if mode!="story" or not ready_to_advance() or chapter in [BASE_LAST_CHAPTER,AFTERLIGHT_LAST,HARBOR_LAST,MERIDIAN_LAST,CINDER_LAST,FOUNDRY_LAST,ORISON_LAST] or chapter >= CHAPTERS.size()-1:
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

func begin_harbor()->bool:
 if mode!="story" or chapter!=AFTERLIGHT_LAST or afterlight_decision not in ["transmit","preserve"] or not harbor_decision.is_empty():return false
 chapter=HARBOR_FIRST;progress=0;elapsed=0
 return true

func choose_harbor(decision:String)->bool:
 if mode!="story" or chapter!=HARBOR_LAST or not ready_to_advance() or not harbor_decision.is_empty() or decision not in ["blueprints","reserve"]:return false
 harbor_decision=decision
 return true

func begin_meridian()->bool:
 if mode!="story" or chapter!=HARBOR_LAST or harbor_decision not in ["blueprints","reserve"] or not meridian_decision.is_empty():return false
 chapter=MERIDIAN_FIRST;progress=0;elapsed=0
 return true

func choose_meridian(decision:String)->bool:
 if mode!="story" or chapter!=MERIDIAN_LAST or not ready_to_advance() or not meridian_decision.is_empty() or decision not in ["broadcast","shelter"]:return false
 meridian_decision=decision
 return true

func begin_cinder()->bool:
 if mode!="story" or chapter!=MERIDIAN_LAST or meridian_decision not in ["broadcast","shelter"] or not cinder_decision.is_empty():return false
 chapter=CINDER_FIRST;progress=0;elapsed=0
 return true

func choose_cinder(decision:String)->bool:
 if mode!="story" or chapter!=CINDER_LAST or not ready_to_advance() or not cinder_decision.is_empty() or decision not in ["cadence","reserve_motion"]:return false
 cinder_decision=decision
 return true

func begin_foundry()->bool:
 if mode!="story" or chapter!=CINDER_LAST or cinder_decision not in ["cadence","reserve_motion"] or not foundry_decision.is_empty():return false
 chapter=FOUNDRY_FIRST;progress=0;elapsed=0
 return true

func choose_foundry(decision:String)->bool:
 if mode!="story" or chapter!=FOUNDRY_LAST or not ready_to_advance() or not foundry_decision.is_empty() or decision not in ["share_forms","keep_templates"]:return false
 foundry_decision=decision
 if decision=="share_forms":add_scrap(35)
 return true

func begin_orison()->bool:
 if mode!="story" or chapter!=FOUNDRY_LAST or foundry_decision not in ["share_forms","keep_templates"] or not orison_decision.is_empty():return false
 chapter=ORISON_FIRST;progress=0;elapsed=0
 return true

func choose_orison(decision:String)->bool:
 if mode!="story" or chapter!=ORISON_LAST or not ready_to_advance() or not orison_decision.is_empty() or decision not in ["all_voices","quiet_interval"]:return false
 orison_decision=decision
 return true

## Application-level transaction around the verified checkpoint writer.
## The normal load/restore path deliberately clears in-progress mission state,
## so rollback must preserve the exact live story values instead.
const STORY_TRANSITION_FIELDS:=["chapter","progress","elapsed","mode","has_checkpoint","scrap","upgrades","echoes","field_records","ending","afterlight_decision","harbor_decision","meridian_decision","cinder_decision","foundry_decision","orison_decision"]
const STORY_COMMITTED:="committed"
const STORY_INVALID:="invalid"
const STORY_STORAGE_ERROR:="storage_error"

func _capture_story_transition()->Dictionary:
 var before:Dictionary={}
 for key:String in STORY_TRANSITION_FIELDS:
  var value:Variant=get(key)
  before[key]=value.duplicate(true) if value is Dictionary else value
 return before

func _rollback_story_transition(before:Dictionary)->void:
 for key:String in STORY_TRANSITION_FIELDS:set(key,before[key])

func commit_story_step(kind:String,decision:String="",path:String=SAVE)->String:
 var before:=_capture_story_transition()
 var changed:=false
 match kind:
  "restart":
   restart();changed=true
  "advance":
   if advance():
    add_scrap(12);changed=true
  "ending":
   if mode=="story" and chapter==BASE_LAST_CHAPTER and ready_to_advance() and ending.is_empty() and decision in ["awaken","wait"]:
    ending=decision;changed=true
  "archive_decision":changed=choose_archive(decision)
  "harbor_decision":changed=choose_harbor(decision)
  "meridian_decision":changed=choose_meridian(decision)
  "cinder_decision":changed=choose_cinder(decision)
  "foundry_decision":changed=choose_foundry(decision)
  "orison_decision":changed=choose_orison(decision)
  "afterlight_begin":changed=begin_afterlight()
  "harbor_begin":changed=begin_harbor()
  "meridian_begin":changed=begin_meridian()
  "cinder_begin":changed=begin_cinder()
  "foundry_begin":changed=begin_foundry()
  "orison_begin":changed=begin_orison()
  _:return STORY_INVALID
 if not changed:return STORY_INVALID
 if path.is_empty() or save_at(path):return STORY_COMMITTED
 _rollback_story_transition(before)
 return STORY_STORAGE_ERROR

func shop_items() -> Array:
 var result := []
 for key in UPGRADES:
  if key in ["chronometer","meteor"]:continue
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
 if not UPGRADES.has(key) or key in ["chronometer","meteor"]:
  return false
 var d:Dictionary = UPGRADES[key]
 var level:int = int(upgrades.get(key,0))
 var price:int = int(d.cost)*(level+1)
 if level>=int(d.limit) or price>scrap:
  return false
 scrap -= price
 upgrades[key]=level+1
 return true

## Replay eligibility is derived from the real checkpoint, never from UI state.
func expedition_sectors()->Array[int]:
 var unlocked:Array[int]=[]
 if not has_checkpoint:return unlocked
 for i in range(mini(chapter+1,CHAPTERS.size())):
  var sector:int=int(CHAPTERS[i].sector)
  if not unlocked.has(sector):unlocked.append(sector)
 unlocked.sort()
 return unlocked

func epilogue_available()->bool:
 return has_checkpoint and chapter==ORISON_LAST and orison_decision in ["all_voices","quiet_interval"]

func afterword_count()->int:
 if not epilogue_available():return 0
 var count:=0
 for row:Dictionary in FieldRecords.afterwords():
  if field_records.get(row.id,false)==true:count+=1
 return count

func epilogue_complete()->bool:
 var marks:=FieldRecords.afterwords()
 return epilogue_available() and not marks.is_empty() and afterword_count()==marks.size()

## Derived payoff: no separate save flag or extra currency. No early reveal.
func synthesis_record()->Dictionary:
 if not epilogue_complete():return {}
 var marks:Array=[]
 var traces:Array=[]
 for row:Dictionary in FieldRecords.afterwords():
  var mark:=localized(row,"mark","mark_ar")
  marks.append(mark)
  var now:=FieldRecords.resolved(row.id,orison_decision)
  var sector_name:String=SECTORS_AR[row.sector] if language=="ar" else SECTORS[row.sector]
  # Keep all eleven primary links. Supplementary evidence is never required
  # to finish the reveal and never exposes a record that was not recovered.
  traces.append(_synthesis_trace(row.anchor_record,now,mark,sector_name,false))
  var supporting:String=str(row.get("supporting_anchor_record",""))
  if not supporting.is_empty() and field_records.get(supporting,false)==true:
   traces.append(_synthesis_trace(supporting,now,mark,sector_name,true))
 return {
  "id":"afterword_synthesis",
  "category":"echo",
  "title":"التوقيع الفارغ" if language=="ar" else "THE EMPTY SIGNATURE",
  "subtitle":"أحد عشر عالماً · حقيقة واحدة" if language=="ar" else "Eleven worlds · one truth",
  "marks":marks,
  "traces":traces,
  "reveal":("حفظت أستيريون رفض كل نسخة سابقة من صقر في قطاع مختلف. محت القيادة ذاكرته لغياب الموافقة، لا لفشله. الخانة الثانية عشرة تخص صقر وحده؛ يستطيع تركها فارغة. الرصيف المتروك والبذرة بلا اسم والثانية الزائدة حفظت جميعها مساحة لهذا الاختيار." if language=="ar" else "Asterion filed each earlier Saqr's refusal in a different sector. Command erased him for missing approval, not failure. The twelfth field belongs to Saqr alone. He can leave it blank. The spare berth, unnamed seed and extra second all preserved room for that choice."),
  "choice":(("تُسمع الأصوات معاً، لكن لا يستطيع أي صوت أن يوقّع نيابة عن آخر." if orison_decision=="all_voices" else "يبقى وقت محمي لكل صوت لم يختر بعد. لا يُحسب الصمت موافقة.") if language=="ar" else ("The voices are heard together; none can sign for another." if orison_decision=="all_voices" else "A protected interval remains for those who have not chosen. Silence cannot count as consent.")),
  "body":"السجلات الإحدى عشرة إيصالات رفض موزعة عبر أستيريون، لا رموز فشل. لا تملك القيادة خانة صقر الثانية عشرة. حفظت المساحات الفارغة الاختيار." if language=="ar" else "The eleven records are refusals filed across Asterion, not failures. Command cannot fill Saqr's twelfth field. The empty spaces preserved the choice."
 }

func _synthesis_trace(anchor_id:String,now:Dictionary,mark:String,sector_name:String,supporting:bool)->Dictionary:
 var old:=FieldRecords.find(anchor_id)
 var owned:bool=field_records.get(anchor_id,false)==true
 return {
  "mark":mark,"sector":sector_name,"anchor_recovered":owned,"supporting":supporting,
  "old_title":localized(old,"title","ar") if owned else ("أثر سابق لم يُستعد" if language=="ar" else "Earlier trace unrecovered"),
  "old_body":localized(old,"body","body_ar") if owned else (("لا يزال الأثر الأول مخفياً في "+sector_name+". يمكنك العودة إلى هذا العالم واستعادته؛ لن يعرض الأرشيف نصاً لم تكتشفه.") if language=="ar" else ("The earlier trace is still hidden in "+sector_name+". Return to that world to recover it; the archive does not reveal unread records.")),
  "new_title":localized(now,"title","ar"),"new_body":localized(now,"body","body_ar")
 }

## Count only records already available from the actual entered chapter.
## A fresh or future world never leaks its names, count or art into the menu.
func expedition_stat(sector:int)->Dictionary:
 if not expedition_sectors().has(sector):return {}
 var total:=1;var owned:=1 if echoes.has("%d:signal"%sector) else 0
 for row:Dictionary in FieldRecords.RECORDS:
  if int(row.sector)!=sector or chapter<int(row.chapter) or (bool(row.get("epilogue",false)) and not epilogue_available()):continue
  total+=1
  if field_records.has(row.id):owned+=1
 return {"recovered":owned,"total":total}

func expedition_stats()->Dictionary:
 var result:Dictionary={}
 for sector in expedition_sectors():result[sector]=expedition_stat(sector)
 return result

## These two methods are used only on a separately loaded story checkpoint
## after the runtime verifies physical expedition discovery.
func recover_expedition_echo(sector:int)->bool:
 if mode!="story" or not expedition_sectors().has(sector):return false
 return discover_echo("%d:signal"%sector)

func recover_expedition_record(id:String,sector:int)->bool:
 if mode!="story" or field_records.has(id) or not expedition_sectors().has(sector):return false
 var spec:=FieldRecords.find(id)
 if spec.is_empty() or int(spec.sector)!=sector or chapter<int(spec.chapter) or (bool(spec.get("epilogue",false)) and not epilogue_available()):return false
 field_records[id]=true;add_scrap(int(spec.reward))
 return true

func discover_echo(id:String)->bool:
 if mode!="story" or id.is_empty() or echoes.has(id):return false
 echoes[id]=true
 add_scrap(7)
 return true

func discover_field_record(id:String)->bool:
 if mode!="story" or field_records.has(id):return false
 var spec:=FieldRecords.find(id)
 if spec.is_empty() or int(spec.sector)!=int(mission().sector) or chapter<int(spec.chapter) or bool(spec.get("epilogue",false)):return false
 field_records[id]=true;add_scrap(int(spec.reward))
 return true

func localized(record:Dictionary,en_key:String,ar_key:String) -> String:
 return String(record.get(ar_key,record.get(en_key,""))) if language=="ar" else String(record.get(en_key,""))

## Derived, read-only record book. No new save mutations, duplicate rewards,
## or spoilers: expose only entered chapters and genuinely recovered echoes.
func archive_entries(echo_catalog:Array)->Array:
 var rows:Array=[]
 for i in range(mini(chapter+1,CHAPTERS.size())):
  var m:Dictionary=CHAPTERS[i]
  rows.append({"category":"story","title":("%02d · "%(i+1))+localized(m,"title","ar"),"body":localized(m,"body","body_ar"),"subtitle":SECTORS_AR[m.sector] if language=="ar" else SECTORS[m.sector]})
 for i in range(echo_catalog.size()):
  if not echoes.has("%d:signal"%i):continue
  rows.append({"category":"echo","title":("صدى %02d"%(i+1)) if language=="ar" else ("ARCHIVE ECHO %02d"%(i+1)),"body":echo_catalog[i][1] if language=="ar" else echo_catalog[i][0],"subtitle":SECTORS_AR[i] if language=="ar" else SECTORS[i]})
 for spec:Dictionary in FieldRecords.RECORDS:
  if not field_records.has(spec.id):continue
  var resolved:=FieldRecords.resolved(spec.id,orison_decision)
  if resolved.is_empty():continue
  rows.append({"category":"echo","title":localized(resolved,"title","ar"),"body":localized(resolved,"body","body_ar"),"subtitle":SECTORS_AR[resolved.sector] if language=="ar" else SECTORS[resolved.sector]})
 if not ending.is_empty():
  rows.append({"category":"decision","title":"قرار السفينة" if language=="ar" else "THE ARK DECISION","body":("أيقظت الركاب." if ending=="awaken" else "حافظت على الحجر وبثثت الأدلة.") if language=="ar" else ("You awakened the sleepers." if ending=="awaken" else "You maintained quarantine and broadcast the evidence."),"subtitle":"القوس الأول" if language=="ar" else "ARC I"})
 if chapter>=AFTERLIGHT_FIRST:
  rows.append({"category":"relic","title":"خيط الصدى" if language=="ar" else "ECHO THREAD","body":"ثبّت التصويب ٠٫٩٥ ثانية لنسج البصمة أو تعطيل آلة عادية وإبطائها ثلاث ثوانٍ. تكلفة ١٨ شحنة." if language=="ar" else "Hold aim for 0.95 seconds to weave a tuned signature or trace an enemy. 18 charge. Ordinary machines stagger and slow for three seconds; exposed unguarded hits +15% for six seconds.","subtitle":"أفترلايت" if language=="ar" else "AFTERLIGHT"})
 if not afterlight_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار الشاهد" if language=="ar" else "THE WITNESS DECISION","body":("مكثف الإشارة: زيادة تجدد الشحنة ١٠٪." if afterlight_decision=="transmit" else "درع الأرشيف: زيادة مدة الدرع ١٫٢٥ ثانية.") if language=="ar" else ("Signal Capacitor: +10% charge regeneration." if afterlight_decision=="transmit" else "Archive Aegis: +1.25 seconds shield duration."),"subtitle":"القوس الثاني" if language=="ar" else "ARC II"})
 if chapter>=HARBOR_FIRST:
  rows.append({"category":"relic","title":"نسج الشبكة" if language=="ar" else "LATTICE FORGE","body":"صوّب نحو مقبس بناء. يتشكل الجسر أو الساتر مادياً بعد التأكد من خلو الموقع." if language=="ar" else "Aim at an authored socket. Reconstruct a real bridge or protective cover after a clearance check. Base cost: 22 charge.","subtitle":"المرفأ المطوي" if language=="ar" else "FOLDED HARBOR"})
 if not harbor_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار المد" if language=="ar" else "THE TIDE DECISION","body":("مصفوفة المخطط: تخفيض تكلفة النسج بأربع شحنات." if harbor_decision=="blueprints" else "درع المد: زيادة السلامة القصوى ١٥ نقطة.") if language=="ar" else ("Blueprint Matrix: Forge costs four fewer charge." if harbor_decision=="blueprints" else "Tide Armor: +15 maximum integrity."),"subtitle":"القوس الثالث" if language=="ar" else "ARC III"})
 if chapter>=MERIDIAN_FIRST:
  rows.append({"category":"relic","title":"رابط المنشور" if language=="ar" else "PRISM LINK","body":"صوّب نحو وصلة ضوئية واستعمل القدرة لتدويرها بين ثلاثة مخارج. لا يتصل المسار المحجوب. التكلفة ٩ شحنات." if language=="ar" else "Aim at an optical station to turn its three ports. A blocked link cannot energize its destination. Base cost: 9 charge.","subtitle":"خزانة الزوال" if language=="ar" else "MERIDIAN VAULT"})
 if not meridian_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار الزوال" if language=="ar" else "THE MERIDIAN DECISION","body":("عدسة الأفق: تخفيض تكلفة رابط المنشور إلى ٥." if meridian_decision=="broadcast" else "الحماية المتأخرة: تمديد حماية ما بعد الإصابة إلى ٠٫٥ ثانية.") if language=="ar" else ("Horizon Lens: Prism Link costs 5 charge." if meridian_decision=="broadcast" else "Quiet Corridor: 0.50s post-hit grace."),"subtitle":"القوس الرابع" if language=="ar" else "ARC IV"})
 if chapter>=CINDER_FIRST:
  rows.append({"category":"relic","title":"مرساة القصور" if language=="ar" else "INERTIA ANCHOR","body":"صوّب نحو محطة مرساة وثبّت السطح عند محاذاته. التكلفة الأساسية ١٤ شحنة، والتثبيت ٨ ثوانٍ." if language=="ar" else "Aim at an Anchor station and latch its aligned deck. Base cost: 14 charge; hold: 8 seconds.","subtitle":"دوامة الجمر" if language=="ar" else "CINDER GYRE"})
 if not cinder_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار الدوامة" if language=="ar" else "THE CINDER DECISION","body":("إيقاع موزع: تكلفة مرساة القصور أقل بثلاث شحنات." if cinder_decision=="cadence" else "احتياطي الحركة: تثبيت إضافي لثلاث ثوانٍ.") if language=="ar" else ("Distributed Cadence: Anchor costs three fewer charge." if cinder_decision=="cadence" else "Motion Reserve: +3s anchor hold."),"subtitle":"القوس الخامس" if language=="ar" else "ARC V"})
 if chapter>=FOUNDRY_FIRST:
  rows.append({"category":"relic","title":"الهيكل المطوي" if language=="ar" else "FOLDFRAME","body":"اطوِ الهيكل لعبور قنوات منخفضة. لا تقف دون مساحة كافية. تكلفة أساسية ١٢ شحنة." if language=="ar" else "Fold the chassis to traverse low ducts. Stand only with physical clearance. Base cost 12 charge.","subtitle":"مسبك التكرار" if language=="ar" else "ITERATION FOUNDRY"})
 if not foundry_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار المسبك" if language=="ar" else "THE FOUNDRY DECISION","body":("مخططات مشتركة: مُنحت ٣٥ خردة." if foundry_decision=="share_forms" else "حفظ القوالب: تكلفة الطي أقل بشحنتين.") if language=="ar" else ("Shared Forms: +35 salvage awarded." if foundry_decision=="share_forms" else "Preserved Templates: Fold costs 2 fewer charge."),"subtitle":"القوس السادس" if language=="ar" else "ARC VI"})
 if chapter>=ORISON_FIRST:
  rows.append({"category":"relic","title":"النظير" if language=="ar" else "COUNTERPART","body":"سجّل مساراً أرضياً حتى ٦ ثوان وأعده كشبح بصري. الإعادة تكلف ١٨ شحنة؛ لا يهاجم الأثر ولا يجمع الموارد." if language=="ar" else "Record a grounded route up to six seconds and replay a visual projection. Playback costs 18 charge; the trace cannot attack or collect.","subtitle":"مصفوفة أوريسون" if language=="ar" else "ORISON ARRAY"})
 var synthesis:=synthesis_record()
 if not synthesis.is_empty():rows.append(synthesis)
 if not orison_decision.is_empty():
  rows.append({"category":"decision","title":"اختيار الرد" if language=="ar" else "THE ORISON REPLY","body":("يسمع الطاقم الرد معاً." if orison_decision=="all_voices" else "حُفظ الرد لفترة استماع هادئة.") if language=="ar" else ("The crew hears the reply together." if orison_decision=="all_voices" else "The reply is preserved for a quiet listening interval."),"subtitle":"القوس السابع" if language=="ar" else "ARC VII"})
 return rows

func snapshot() -> Dictionary:
 return {"version":SAVE_VERSION,"chapter":chapter,"scrap":scrap,"upgrades":upgrades.duplicate(),"echoes":echoes.duplicate(),"field_records":field_records.duplicate(),"language":language,"difficulty":difficulty,"camera":camera_mode,"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"sfx_volume":sfx_volume,"ambience_volume":ambience_volume,"cue_volume":cue_volume,"haptics":haptics,"reduced_motion":reduced_motion,"reticle":reticle_style,"anchor_assist":anchor_assist,"touch_layout":touch_layout,"ending":ending,"afterlight_decision":afterlight_decision,"harbor_decision":harbor_decision,"meridian_decision":meridian_decision,"cinder_decision":cinder_decision,"foundry_decision":foundry_decision,"orison_decision":orison_decision,"has_checkpoint":has_checkpoint}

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
 if decision!="" and idx<AFTERLIGHT_LAST:return false
 if idx>=HARBOR_FIRST and decision not in ["transmit","preserve"]:return false
 var harbor:Variant=data.get("harbor_decision","")
 if harbor not in ["","blueprints","reserve"]:return false
 if harbor!="" and idx<HARBOR_LAST:return false
 if idx>=MERIDIAN_FIRST and harbor not in ["blueprints","reserve"]:return false
 var meridian:Variant=data.get("meridian_decision","")
 if meridian not in ["","broadcast","shelter"]:return false
 if meridian!="" and idx<MERIDIAN_LAST:return false
 if idx>=CINDER_FIRST and meridian not in ["broadcast","shelter"]:return false
 var cinder:Variant=data.get("cinder_decision","")
 if cinder not in ["","cadence","reserve_motion"]:return false
 if cinder!="" and idx<CINDER_LAST:return false
 if idx>=FOUNDRY_FIRST and cinder not in ["cadence","reserve_motion"]:return false
 var foundry:Variant=data.get("foundry_decision","")
 if foundry not in ["","share_forms","keep_templates"]:return false
 if foundry!="" and idx<FOUNDRY_LAST:return false
 if idx>=ORISON_FIRST and foundry not in ["share_forms","keep_templates"]:return false
 var orison:Variant=data.get("orison_decision","")
 if orison not in ["","all_voices","quiet_interval"]:return false
 return orison=="" or idx==ORISON_LAST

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
 harbor_decision=str(data.get("harbor_decision",""))
 meridian_decision=str(data.get("meridian_decision",""))
 cinder_decision=str(data.get("cinder_decision",""))
 foundry_decision=str(data.get("foundry_decision",""))
 orison_decision=str(data.get("orison_decision",""))
 has_checkpoint=bool(data.get("has_checkpoint",false)) if data.get("has_checkpoint",false) is bool else false
 echoes.clear();var read_echoes:Variant=data.get("echoes",{})
 if read_echoes is Dictionary:
  for key in read_echoes:
   if str(key) in ["0:signal","1:signal","2:signal","3:signal","4:signal","5:signal","6:signal","7:signal","8:signal","9:signal","10:signal"] and read_echoes[key]==true:echoes[str(key)]=true
 field_records.clear()
 var raw_records:Variant=data.get("field_records",{})
 if raw_records is Dictionary:
  for spec:Dictionary in FieldRecords.RECORDS:
   if idx>=int(spec.chapter) and raw_records.get(spec.id,false)==true and (not bool(spec.get("epilogue",false)) or epilogue_available()):field_records[spec.id]=true
 progress=0; elapsed=0; mode="story"
 return true

## Shared staged commit for checkpoint and preferences. The last valid primary
## is copied to a separately staged backup before either stable file changes.
## No interrupted or invalid primary is ever promoted to the recovery backup.
func _save_verified(path:String,payload:Dictionary,validator:Callable)->bool:
 # A directory at any staged file name is a real filesystem collision.
 # Reject before opening or copying, leaving the last two good records intact.
 for candidate in [path,path+".pending",path+".previous",path+".previous.pending"]:
  if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(candidate)):return false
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

func checkpoint_artifacts_present(path:String=SAVE)->bool:
 for p in [path,path+".previous",path+".pending",path+".previous.pending"]:
  if FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(p)):return true
 return false

## Before an expressly confirmed new story overwrites an unreadable save,
## preserve its existing byte-for-byte evidence locally. This never interprets
## or promotes a damaged/staged file. Content-addressed copies avoid duplicates.
func preserve_unreadable_checkpoint(path:String=SAVE)->bool:
 for p in [path,path+".previous",path+".pending",path+".previous.pending"]:
  var absolute:=ProjectSettings.globalize_path(p)
  if DirAccess.dir_exists_absolute(absolute):return false
  if not FileAccess.file_exists(p):continue
  var file:=FileAccess.open(p,FileAccess.READ)
  if file==null:return false
  var size:=file.get_length();file.close()
  if size>1048576:return false # not a normal checkpoint; do not duplicate arbitrary data
  var digest:=FileAccess.get_sha256(p)
  if digest.is_empty():return false
  var target:String=str(p)+".unreadable-"+digest
  if not FileAccess.file_exists(target):
   var stage:String=target+".partial"
   if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stage)):return false
   if not FileAccess.file_exists(stage) or FileAccess.get_sha256(stage)!=digest:
    if DirAccess.copy_absolute(absolute,ProjectSettings.globalize_path(stage))!=OK:return false
   if FileAccess.get_sha256(stage)!=digest:return false
   if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(target))!=OK:return false
  if FileAccess.get_sha256(target)!=digest:return false
 return true

func load_at(path:String=SAVE) -> bool:
 for p in [path,path+".previous"]:
  var parsed:Variant=_parse_file(p)
  if parsed is Dictionary and restore(parsed):return true
 return false

func _settings_snapshot()->Dictionary:
 return {"version":SAVE_VERSION,"language":language,"difficulty":difficulty,"camera":camera_mode,"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"sfx_volume":sfx_volume,"ambience_volume":ambience_volume,"cue_volume":cue_volume,"haptics":haptics,"reduced_motion":reduced_motion,"reticle":reticle_style,"anchor_assist":anchor_assist,"touch_layout":touch_layout}

func _valid_settings(data:Variant)->bool:
 return data is Dictionary and _integer(data.get("version",0),0,100,0)==SAVE_VERSION

func save_settings(path:String=SETTINGS)->bool:
 var saved:=_save_verified(path,_settings_snapshot(),_valid_settings)
 if saved and path==SETTINGS:settings_dirty=false
 return saved

## Pure canonicalization: null is the invalid sentinel (false and zero valid).
static func normalized_setting(name:String,value:Variant)->Variant:
 match name:
  "language":return value if value is String and value in ["en","ar"] else null
  "difficulty":
   if value is String:
    var index:=["easy","normal","hard"].find(value)
    return index if index>=0 else null
   if value is int or value is float:
    if is_finite(float(value)):return int(clampf(float(value),0,2))
  "camera":return value if value is String and value in ["fpp","tpp"] else null
  "graphics":return value if value is String and value in ["performance","balanced","quality"] else null
  "sensitivity":return value if value is String and value in ["low","normal","high"] else null
  "volume","sfx_volume","ambience_volume","cue_volume":
   if (value is float or value is int) and is_finite(float(value)):return int(clampf(float(value),0,100))
  "haptics","reduced_motion","anchor_assist":return value if value is bool else null
  "reticle":return value if value is String and value in ["standard","focus","contrast"] else null
  "touch_layout":return value if value is String and value in [TouchLayout.RIGHT_AIM,TouchLayout.LEFT_AIM] else null
 return null

static func setting_property(name:String)->String:
 return "camera_mode" if name=="camera" else ("reticle_style" if name=="reticle" else name)

## Synchronous staged-write transaction: apply only the changed field, and
## restore its exact prior value on failure. No writes on unchanged selections.
func commit_setting(name:String,value:Variant,path:String=SETTINGS)->String:
 var normalized:Variant=normalized_setting(name,value)
 if normalized==null:return SETTING_INVALID
 var property:=setting_property(name)
 var previous:Variant=get(property)
 if previous==normalized:
  if path==SETTINGS and settings_dirty:
   return SETTING_UNCHANGED if save_settings(path) else SETTING_STORAGE_ERROR
  return SETTING_UNCHANGED
 set(property,normalized)
 if save_settings(path):return SETTING_CHANGED
 set(property,previous)
 return SETTING_STORAGE_ERROR

## Camera controls remain functional during active gameplay even if storage
## fails; the next explicit preference commit can retry this dirty session value.
func use_session_camera(mode:String)->void:
 if mode not in ["fpp","tpp"]:return
 camera_mode=mode;settings_dirty=true

func commit_touch_layout(value:Variant,path:String=SETTINGS)->bool:
 return commit_setting("touch_layout",value,path) in [SETTING_CHANGED,SETTING_UNCHANGED]

func load_settings(path:String=SETTINGS)->bool:
 for p in [path,path+".previous"]:
  var data:Variant=_parse_file(p)
  if not _valid_settings(data):continue
  language="ar" if data.get("language","en")=="ar" else "en"
  camera_mode="tpp" if data.get("camera","fpp")=="tpp" else "fpp"
  difficulty=_integer(data.get("difficulty",1),0,2,1)
  _restore_runtime_preferences(data)
  if path==SETTINGS:settings_dirty=p!=path
  return true
 if path==SETTINGS:
  settings_dirty=FileAccess.file_exists(path) or FileAccess.file_exists(path+".previous") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))
 return false

func _restore_runtime_preferences(data:Dictionary)->void:
 touch_layout=TouchLayout.normalize(data.get("touch_layout",TouchLayout.RIGHT_AIM))
 graphics=str(data.get("graphics","balanced")) if str(data.get("graphics","balanced")) in ["performance","balanced","quality"] else "balanced"
 sensitivity=str(data.get("sensitivity","normal")) if str(data.get("sensitivity","normal")) in ["low","normal","high"] else "normal"
 var pv:Variant=data.get("volume",100)
 volume=_integer(pv,0,100,100)
 sfx_volume=_integer(data.get("sfx_volume",100),0,100,100)
 ambience_volume=_integer(data.get("ambience_volume",100),0,100,100)
 cue_volume=_integer(data.get("cue_volume",100),0,100,100)
 haptics=bool(data.get("haptics",true)) if data.get("haptics",true) is bool else true
 reduced_motion=bool(data.get("reduced_motion",false)) if data.get("reduced_motion",false) is bool else false
 anchor_assist=bool(data.get("anchor_assist",false)) if data.get("anchor_assist",false) is bool else false
 var style:=str(data.get("reticle","standard"))
 reticle_style=style if style in ["standard","focus","contrast"] else "standard"

func runtime_preferences()->Dictionary:
 return {"graphics":graphics,"sensitivity":sensitivity,"volume":volume,"sfx_volume":sfx_volume,"ambience_volume":ambience_volume,"cue_volume":cue_volume,"haptics":haptics,"reduced_motion":reduced_motion,"reticle":reticle_style,"anchor_assist":anchor_assist,"touch_layout":touch_layout}

## A complete committed display model; never emits a UI action.
func ui_preferences()->Dictionary:
 var result:=runtime_preferences()
 result["language"]=language;result["difficulty"]=["easy","normal","hard"][difficulty];result["camera"]=camera_mode
 return result

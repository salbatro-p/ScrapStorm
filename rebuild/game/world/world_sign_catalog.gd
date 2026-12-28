extends RefCounted
## Diegetic sign language: functional wayfinding translates; technical IDs
## and deliberately paired bilingual inscriptions keep their identity.
const LATIN_FONT=preload("res://assets/ui/fonts/world_latin.tres")
const ARABIC_FONT=preload("res://assets/ui/fonts/world_arabic.tres")
const CODES=["IC–01","RD–02","FG–03","DP–04","ES–05","EL–06","FH–07","MV–08","CG–09","IF–10","OA–11"]
const PAIRED_EN=["I · COMPRESSION","II · RECALIBRATION","III · PERSISTENCE","CHASSIS / XVIII"]
const PAIRED_AR=["١ · الضغط","٢ · المعايرة","٣ · الاستمرار","الهيكل الثامن عشر"]
const EXACT={
 "ARCHIVE / A":"الأرشيف / أ",
 "FOUNDRY / 01":"المسبك / ٠١",
 "LOCK 0 1":"قفل ٠١",
 "MEMORY / C":"الذاكرة / ج",
 "RESIDENCE / N":"السكن / شمال",
 "SUSPENDED SKY":"السماء المعلقة",
 "CINDER EXCHANGE":"مبادل الجمر",
 "ORE EXTRACTOR":"مستخرج الخام",
 "DORMANCY / 03":"السبات / ٠٣",
 "SEED ARCHIVE":"أرشيف البذور",
 "SEED VAULT / N":"خزانة البذور / شمال",
 "INTAKE / PURGE":"السحب / التطهير",
 "N2 / SEALED":"نيتروجين / محكم",
 "PRESSURE / SEALED":"الضغط / محكم",
 "PRESSURE SANCTUM":"ملاذ الضغط",
 "FAR-SIDE ARRAY":"مصفوفة الجانب البعيد",
 "HELM / OBSERVATORY":"القيادة / المرصد",
 "SUN-6":"شمس-٦",
 "ASTERION / SURVEY":"أستيريون / المسح",
 "GLASS CAUSEWAY":"الممر الزجاجي",
 "SEED PRISM":"منشور البذور",
 "TIDAL OBSERVATORY":"مرصد المد",
 "WITNESS SANCTUARY":"ملاذ الشاهد",
 "TIDE LEDGER // 07":"سجل المد / ٠٧",
 "MERIDIAN ARCHIVE / 08":"أرشيف الزوال / ٠٨",
 "CONSERVATION ENGINE":"محرك الحفظ",
 "TEMPLATE ARCHIVE":"أرشيف القوالب"
}
const PREFIXES={
 "CAST / ":"صب / ","LOCK ":"قفل ","SALVAGE / ":"خردة / ","KILN ":"فرن ",
 "ORE-":"خام-","BIO / ":"أحياء / ","AIRLOCK / ":"معبر / ","NAV ":"ملاحة ",
 "DRY DOCK ":"حوض جاف ","FORGE ":"نسج ","PUMP ":"مضخة ",
 "OBSERVATORY ":"مرصد ","GYRE / ":"دوامة / ","CHASSIS / ":"هيكل / ",
 "PRESS ":"مكبس ","REPAIR RACK ":"رف إصلاح ","SERVICE ":"صيانة "
}
static func arabic_digits(text:String)->String:
 var result:=text
 for i in 10:result=result.replace(str(i),"٠١٢٣٤٥٦٧٨٩".substr(i,1))
 return result
static func normalize(text:String)->String:
 var s:=text.strip_edges()
 while "  " in s:s=s.replace("  "," ")
 return s
static func describe(text:String)->Dictionary:
 var norm:=normalize(text)
 if norm in CODES or (norm.begins_with("R-") and norm.substr(2).is_valid_int()):
  return {"text":text,"policy":"identifier"}
 if norm in PAIRED_EN:return {"text":text,"policy":"paired_latin"}
 if norm in PAIRED_AR:return {"text":text,"policy":"paired_arabic"}
 if EXACT.has(norm):return {"text":EXACT[norm],"policy":"translated"}
 for prefix:String in PREFIXES:
  if norm.begins_with(prefix):
   var suffix:=norm.substr(prefix.length())
   if suffix.is_valid_int():return {"text":PREFIXES[prefix]+arabic_digits(suffix),"policy":"translated"}
 return {"text":text,"policy":"unclassified"}
## Max physical line width remains the original Latin sign's width. Use the
## Arabic face for Arabic glyph shaping, not the Latin font's fallback metrics.
static func register(label:Label3D)->void:
 var source:=label.text
 var entry:=describe(source)
 label.set_meta("sign_original",source)
 label.set_meta("sign_arabic",str(entry.text))
 label.set_meta("sign_policy",str(entry.policy))
 var font:Font=ARABIC_FONT if entry.policy=="paired_arabic" else LATIN_FONT
 label.set_meta("sign_base_pixel_size",label.pixel_size)
 label.set_meta("sign_base_width",maxf(1.0,font.get_string_size(source,HORIZONTAL_ALIGNMENT_LEFT,-1.0,label.font_size).x))
static func apply(label:Label3D,language:String)->void:
 if not label.has_meta("sign_original"):return
 var policy:String=label.get_meta("sign_policy")
 var is_ar:=policy=="paired_arabic" or (language=="ar" and policy=="translated")
 var title:String=label.get_meta("sign_arabic") if is_ar else label.get_meta("sign_original")
 var font:Font=ARABIC_FONT if is_ar else LATIN_FONT
 var direction:=TextServer.DIRECTION_RTL if is_ar else TextServer.DIRECTION_LTR
 if label.text==title and label.font==font and label.text_direction==direction:return
 label.font=font;label.text_direction=direction;label.text=title
 var width:=maxf(1.0,font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1.0,label.font_size).x)
 var base:float=label.get_meta("sign_base_width")
 label.pixel_size=float(label.get_meta("sign_base_pixel_size"))*minf(1.0,base/width)

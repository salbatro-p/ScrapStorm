extends SceneTree
## Old checkpoint writer and new checkpoint reader, isolated fixture files only.
const Campaign=preload("res://gameplay/campaign.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var args:=OS.get_cmdline_user_args()
 var directory:=args[0]
 var write:=args[1]=="write"
 DirAccess.make_dir_recursive_absolute(directory)
 for bits in range(4):
  var path:=directory+"/v34-%d.json"%bits
  var c:=Campaign.new()
  if write:
   c.restart();c.chapter=9;c.scrap=150;c.language="ar";c.camera_mode="tpp"
   ck(c.buy("armor"),"old armor acquired")
   if bits&1:ck(c.buy("chronometer"),"old paid chronometer purchase")
   if bits&2:ck(c.buy("meteor"),"old paid meteor purchase")
   ck(c.save_at(path),"old checkpoint created")
  else:
   var sha:=FileAccess.get_sha256(path)
   ck(c.load_at(path),"reads actual v22.34 save %d"%bits)
   var balance:=150-18-(28 if bits&1 else 0)-(35 if bits&2 else 0)
   ck(c.scrap==balance and c.chapter==9 and c.language=="ar" and c.camera_mode=="tpp","unchanged chapter, balance, settings")
   ck(int(c.upgrades.get("chronometer",0))==(1 if bits&1 else 0),"jammer entitlement")
   ck(int(c.upgrades.get("meteor",0))==(1 if bits&2 else 0),"cascade entitlement")
   ck(int(c.upgrades.get("armor",0))==1,"unrelated entitlement")
   ck(c.save_at(directory+"/new-%d.json"%bits),"candidate writes separate checkpoint")
   var reopened:=Campaign.new();ck(reopened.load_at(directory+"/new-%d.json"%bits),"candidate relaunch reads")
   ck(reopened.snapshot()==c.snapshot(),"relaunch preserves all snapshot fields")
   ck(FileAccess.get_sha256(path)==sha,"source v34 checkpoint untouched")
 print("REFORGE_SAVE_COMPATIBILITY ",checks-failures,"/",checks)
 quit(1 if failures else 0)

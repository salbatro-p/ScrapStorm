extends SceneTree
const Campaign=preload("res://gameplay/campaign.gd")
func _initialize()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2:quit(2);return
 var c=Campaign.new()
 if not c.load_at(args[0]) or c.chapter not in [9,11] or c.ending!="awaken" or c.scrap<468 or not c.upgrades.is_empty():quit(3);return
 var earned:int=c.scrap
 for key in ["armor","armor","armor","battery","battery","battery","shield","shield","shield","cannon","cannon","conductor","chronometer"]:
  if not c.buy(key):quit(4);return
 c.graphics="performance"
 if not c.save_at(args[1]):quit(5);return
 print("QA_ARC_FIXTURE actual prior completed route cash=",earned," remaining=",c.scrap," upgrades=",c.upgrades)
 quit()

extends SceneTree
## Generate a disposable native-device checkpoint from an actual earned
## controller route, with only ordinary production shop purchases. Not
## a whole campaign test or a player save.
const Campaign=preload("res://gameplay/campaign.gd")
func _initialize()->void:
 var source:=OS.get_environment("SCRAPSTORM_EARNED_SAVE")
 var sha:=FileAccess.get_sha256(source);var c:=Campaign.new()
 if not c.load_at(source) or c.chapter!=15 or c.meridian_decision!="broadcast":quit(1);return
 var before:=c.scrap
 var bought:=[]
 for pair in [["armor",3],["battery",3],["cannon",2],["chronometer",1],["conductor",1],["shield",3]]:
  for i in int(pair[1]):
   if not c.buy(str(pair[0])):quit(1);return
   bought.append(pair[0])
 c.graphics="performance";c.camera_mode="fpp";c.language="en";c.anchor_assist=false
 if not c.save_at("user://cinder-lab-fixture.json") or FileAccess.get_sha256(source)!=sha:quit(1);return
 print("CINDER_LAB_FIXTURE ",JSON.stringify({"source_sha":sha,"before":before,"after":c.scrap,"purchases":bought,"fixture_sha":FileAccess.get_sha256("user://cinder-lab-fixture.json")}))
 quit(0)

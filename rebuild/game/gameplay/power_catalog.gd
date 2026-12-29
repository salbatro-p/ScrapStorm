extends RefCounted
## Unlocks are derived from completed narrative milestones, never a shop purchase.
const MODULES:=[["arc",0],["pulse",2],["shield",4],["slow",7],["plasma",8],["thread",10]]
static func available(chapter:int,finale_done:bool)->Array[String]:
 var result:Array[String]=[]
 for module in MODULES:
  if chapter>=module[1]:result.append(module[0])
 if finale_done:result.append("meteor")
 return result
static func next_power(current:String,chapter:int,finale_done:bool)->String:
 var powers:=available(chapter,finale_done)
 return powers[(powers.find(current)+1)%powers.size()]

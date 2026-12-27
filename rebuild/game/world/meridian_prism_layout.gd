extends RefCounted
## Fictional authored signal graph. Endpoints are real positions in the game;
## the correct path is a discoverable connection, not a guessed Boolean.
const POINTS:={
 "source":Vector3(0,1.9,42),"a":Vector3(-18,1.9,20),"b":Vector3(18,1.9,4),"c":Vector3(-17,1.9,-17),"receiver":Vector3(0,1.9,-36),
 "a0":Vector3(-36,1.9,27),"a2":Vector3(-34,1.9,5),
 "b0":Vector3(36,1.9,6),"b1":Vector3(33,1.9,-12),
 "c1":Vector3(-34,1.9,-31),"c2":Vector3(-38,1.9,-6),
 "ward_source":Vector3(-10,1.9,-31),"ward":Vector3(10,1.9,-34),
 "ward_receiver":Vector3(14,1.9,-47),"ward0":Vector3(26,1.9,-31),"ward2":Vector3(25,1.9,-45)
}
const PORTS:={"a":["a0","b","a2"],"b":["b0","b1","c"],"c":["receiver","c1","c2"],"ward":["ward0","ward_receiver","ward2"]}
const INITIAL:={"a":0,"b":0,"c":1,"ward":0}
const SOLUTION:={"a":1,"b":2,"c":0}
const ORDER:=["a","b","c"]
static func port(id:String,orientation:int)->String:
 if not PORTS.has(id):return ""
 return PORTS[id][posmod(orientation,3)]
static func direction(id:String,orientation:int)->Vector3:
 var destination:=port(id,orientation)
 if destination.is_empty():return Vector3.FORWARD
 return (POINTS[destination]-POINTS[id]).normalized()
static func yaw(id:String,orientation:int)->float:
 var d:=direction(id,orientation)
 return atan2(-d.x,-d.z)

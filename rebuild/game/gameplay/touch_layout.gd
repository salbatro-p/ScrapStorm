extends RefCounted
## Common screen-space geometry shared by runtime input ownership and HUD
## controls. Handedness is independent of the interface's language/RTL.
const RIGHT_AIM:="right_aim"
const LEFT_AIM:="left_aim"
static func normalize(value:Variant)->String:
 return LEFT_AIM if str(value)==LEFT_AIM else RIGHT_AIM
static func move_side(screen_x:float,viewport_width:float,layout:String)->bool:
 if viewport_width<=0.0:return false
 return screen_x>viewport_width*.55 if layout==LEFT_AIM else screen_x<viewport_width*.45
static func control_rect(rect:Rect2,virtual_width:float,layout:String)->Rect2:
 if layout!=LEFT_AIM:return rect
 return Rect2(virtual_width-rect.position.x-rect.size.x,rect.position.y,rect.size.x,rect.size.y)

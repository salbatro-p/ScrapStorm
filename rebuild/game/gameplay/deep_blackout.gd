extends CanvasLayer
## Optical blackout: zero scene luminance without changing physics,
## camera position, collisions, sound, controls or the HUD canvas (layer 20).
## On reconnection the actual directional SpotLight3D reveals the live scene.
var curtain:ColorRect
func _ready()->void:
 layer=4
 curtain=ColorRect.new()
 curtain.name="OpticalCurtain"
 curtain.color=Color.BLACK
 curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
 curtain.focus_mode=Control.FOCUS_NONE
 add_child(curtain)
 curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 visible=false
func set_blackout(enabled:bool)->void:
 if visible!=enabled:visible=enabled
static func applies(sector:int,chapter:int,mode:String)->bool:
 return sector==3 and chapter==5 and mode=="story"

extends RefCounted
## Transform OS physical insets into virtual viewport space. Immersive Android
## can still reveal transient system navigation while reporting a full safe
## area. Reserve a stable conservative margin around touch controls in landscape.
const LANDSCAPE_SIDE_GUARD:=0.13
const TOP_GUARD:=0.04
const BOTTOM_GUARD:=0.12
static func project_rect(full:Vector2,physical:Vector2,reported:Rect2i,android:bool)->Rect2:
 if physical.x<=0 or physical.y<=0 or full.x<=0 or full.y<=0:return Rect2(Vector2.ZERO,full)
 var bounds:=Rect2(Vector2.ZERO,physical)
 var os_rect:=Rect2(Vector2(reported.position),Vector2(reported.size)).intersection(bounds)
 if os_rect.size.x<physical.x*0.7 or os_rect.size.y<physical.y*0.7:os_rect=bounds
 if android:
  var short:=minf(physical.x,physical.y)
  # Symmetric lateral guard remains stable when the 3-button bar is revealed
  # on either physical edge; conservative bottom guard covers gesture/nav UI.
  var side:=short*LANDSCAPE_SIDE_GUARD if physical.x>=physical.y else short*0.035
  var top:=short*TOP_GUARD
  var bottom:=short*BOTTOM_GUARD
  var fallback:=Rect2(Vector2(side,top),Vector2(physical.x-side*2,physical.y-top-bottom))
  os_rect=os_rect.intersection(fallback)
  if os_rect.size.x<physical.x*0.5 or os_rect.size.y<physical.y*0.5:os_rect=fallback
 var ratio:=full/physical
 return Rect2(os_rect.position*ratio,os_rect.size*ratio)

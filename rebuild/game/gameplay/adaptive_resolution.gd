extends RefCounted
## Conservative Android-only Performance resolution governor. It adjusts only
## the 3D render buffer, never physics, UI or the camera. Sustained windows,
## a high recovery threshold, and a hard floor prevent flicker/oscillation.
const WINDOW_US:=2_000_000
const FLOOR:=.55
const STEP:=.05
var base:=.65
var scale:=.65
var low_windows:=0
var high_windows:=0
var _start:=0
var _frames:=0
func configure(cap:float)->void:
 base=clampf(cap,FLOOR,1.0);scale=base
 reset_window()
func reset_window()->void:
 _start=0;_frames=0;low_windows=0;high_windows=0
func evaluate(fps:float)->float:
 if not is_finite(fps) or fps<=0.0:return scale
 if fps<24.0:
  low_windows+=1;high_windows=0
  if low_windows>=2:
   scale=maxf(FLOOR,snappedf(scale-STEP,.01));low_windows=0
 elif fps>42.0:
  high_windows+=1;low_windows=0
  if high_windows>=5:
   scale=minf(base,snappedf(scale+STEP,.01));high_windows=0
 else:
  low_windows=0;high_windows=0
 return scale
func tick(now:int,eligible:bool)->float:
 if not eligible:
  reset_window();return scale
 if _start==0:
  _start=now;_frames=0;return scale
 _frames+=1
 var elapsed:=now-_start
 if elapsed<WINDOW_US:return scale
 var fps:=float(_frames)*1000000.0/float(elapsed)
 _start=now;_frames=0
 return evaluate(fps)

# Frame-synchronous directional feedback — v22.28 / code 68

The production HUD previously updated bearing/reticle yaw together with expensive label, targeting and control work at a 75ms cadence. During a rapid turn the visible objective arrow and incoming-hit orientation could remain stale between refreshes. Epic's event-driven UMG guidance (https://dev.epicgames.com/documentation/en-us/unreal-engine/driving-ui-updates-with-events-in-unreal-engine) and Godot's cached CanvasItem draw guidance (https://docs.godotengine.org/en/stable/classes/class_canvasitem.html) support isolating small dynamic changes instead of rebuilding the HUD.

## Implementation
Render-frame direction only: cached current objective reference cleared on sector release; yaw and relative bearing update directly, no new targeting raycasts, labels, progress/cooldown refresh, combat information, or gameplay changes. Static compass track and a Polygon2D arrow: rotation is a transform and only alignment color changes invalidate the arrow. Incoming direction updates only with actual yaw; the hit animation already redraws while active. Pause/resume and stale reference behavior preserved.

## Evidence
32 controlled real-look samples with default HUD cadence and production render-frame path: previous max nav and incoming direction lag 30.94 degrees, new zero in those samples. Local stationary render-update mean 0.3892 → 1.9628 microseconds (not mobile FPS). 83/83 in real Main, including both FPP/TPP, motion, pause/resume, cached waypoint cleanup, same UI nodes, zero compass redraws and only three arrow redraws across 24 turns. Initial Control arrow prototype redrew every turn, rejected; Polygon2D revision retains geometry.
Eight paired real Godot WebGL UI renders in English/Arabic, Performance/Quality, varied bearings: identical draw/primitive counts and every RGB pixel exactly equal. No claim about human gameplay or phone FPS. Full campaign route records and save format unchanged.

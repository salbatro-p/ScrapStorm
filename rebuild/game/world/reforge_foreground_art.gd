extends RefCounted
## Foreground replacements for the old shared warehouse vocabulary.
## The source world still executes every original collision call. These visual
## shells are built at those exact authored footprints; all are non-interactive.
const ART=preload("res://world/reforge_sector_art.gd")
const ROCK_COLORS:Array[Color]=[Color("#392b26"),Color("#93694b"),Color("#c39c76"),Color("#674934"),Color("#b88758"),Color("#4b3229")]
const ICE_COLORS:Array[Color]=[Color("#385963"),Color("#5b8c94"),Color("#83b7bd"),Color("#a7d6d4"),Color("#c9e5dc")]
const HULL_COLORS:Array[Color]=[Color("#13292f"),Color("#29464b"),Color("#486269"),Color("#778987"),Color("#94725b")]

static func tri(a, p:Vector3,q:Vector3,r:Vector3,normal:Vector3,col:Color,uv_axis:=Vector3(1,0,1))->void:
	# Texture coordinates are authored in metres for coherent continuous strata.
	for v:Vector3 in [p,q,r]:
		a.surface.set_color(col)
		a.surface.set_normal(normal)
		a.surface.set_uv(Vector2(v.dot(uv_axis)*.17,v.y*.18))
		a.surface.add_vertex(v)
	a.triangles+=1

static func quad(a,p:Vector3,q:Vector3,r:Vector3,s:Vector3,normal:Vector3,col:Color,axis:=Vector3(1,0,1))->void:
	tri(a,p,q,r,normal,col,axis);tri(a,p,r,s,normal,col,axis)

static func ring_position(p:Vector3,radius:float,y:float,k:int,segments:int,variation:float,seed:float)->Vector3:
	var angle:=TAU*float(k)/float(segments)
	var variation_scale:=1.0+variation*(.5+.5*sin(angle*5.0+seed))
	return p+Vector3(cos(angle)*radius*variation_scale,y,sin(angle)*radius*variation_scale)

static func strata(a,center:Vector3,radius:float,height:float,seed:float,palette:Array[Color]=ROCK_COLORS)->void:
	# Polygon ring radius is slightly above the collider's exact radius:
	# 16-face chords remain within ~4cm of the original physical cylinder.
	var sides:=16
	var layers:=[0.0,.10,.28,.48,.68,.84,1.0]
	var bands:=[1,3,2,4,0,1]
	for j in range(layers.size()-1):
		for k in sides:
			var n:=(k+1)%sides
			var p:=ring_position(center,radius*1.024,height*layers[j],k,sides,.018,seed+j)
			var q:=ring_position(center,radius*1.024,height*layers[j],n,sides,.018,seed+j)
			var r:=ring_position(center,radius*1.024,height*layers[j+1],n,sides,.018,seed+j+1)
			var s:=ring_position(center,radius*1.024,height*layers[j+1],k,sides,.018,seed+j+1)
			# Tilt the visible geological seams; the solid boundary remains at radius.
			if j>0:
				p.y+=sin(k*.7+seed+j)*height*.027;q.y+=sin(n*.7+seed+j)*height*.027
			if j<layers.size()-2:
				r.y+=sin(n*.7+seed+j+1)*height*.027;s.y+=sin(k*.7+seed+j+1)*height*.027
			var normal:=Vector3(cos(TAU*(k+.5)/sides),.05,sin(TAU*(k+.5)/sides)).normalized()
			var col:=palette[(bands[j]+int(seed)%3)%palette.size()].lightened(.03*sin(k+seed))
			quad(a,p,s,r,q,normal,col,Vector3(-normal.z,0,normal.x))
	for k in sides:
		var normal:=Vector3.UP
		var p:=ring_position(center,radius*1.024,height,k,sides,.018,seed+6)
		var q:=ring_position(center,radius*1.024,height,(k+1)%sides,sides,.018,seed+6)
		tri(a,center+Vector3(0,height,0),q,p,normal,palette[2])

static func wall_point(side:float,axis:int,x:float,h:float,outward:float)->Vector3:
	return Vector3(side*(38.0+outward),h,x) if axis==0 else Vector3(x,h,side*(38.0+outward))

static func wall(a,side:float,axis:int,height:float,style:int)->void:
	# The inside plane is exactly the old wall collision face (±38 m).
	# Relief is only outward or above the former wall, never a new walkable ledge.
	var normal:=Vector3(-side,0,0) if axis==0 else Vector3(0,0,-side)
	var repeat_axis:=Vector3(0,0,1) if axis==0 else Vector3(1,0,0)
	for i in range(10):
		var start:float=-40+i*8
		var end:=start+8
		match style:
			1:
				var levels:=[0.0,.18,.39,.62,.82,1.0,1.34]
				for j in range(levels.size()-1):
					var h0:float=height*levels[j];var h1:float=height*levels[j+1]
					var w0:float=sin(i*1.48+j*.91)*.22 if j>0 else 0.0
					var w1:float=sin((i+1)*1.48+j*.91)*.22 if j>0 else 0.0
					var t0:float=sin(i*1.48+(j+1)*.91)*.22 if j>0 else 0.0
					var t1:float=sin((i+1)*1.48+(j+1)*.91)*.22 if j>0 else 0.0
					var relief:float=.00 if j<2 else .16*(j%3)
					var p:=wall_point(side,axis,start,h0+w0,relief)
					var q:=wall_point(side,axis,end,h0+w1,relief)
					var r:=wall_point(side,axis,end,h1+t1,relief)
					var s:=wall_point(side,axis,start,h1+t0,relief)
					quad(a,p,q,r,s,normal,ROCK_COLORS[(j+i/3)%ROCK_COLORS.size()],repeat_axis)
				# Geological angular cap; nontraversable above the boundary.
				a.pillar(wall_point(side,axis,start+4,height+2.4,2.4),Vector3(4.9,4.8+sin(i)*1.7,6.4),ROCK_COLORS[1+i%3],Vector3(.14*sin(i),.22*i,.16*side),true)
			2:
				# Opaque basal ice membrane, asymmetric growing frost petals.
				var levels:=[0.,.16,.46,.79,1.0]
				for j in 4:
					var outward:float=.06 if j<2 else .45*(j-1)
					var p:=wall_point(side,axis,start,height*levels[j],outward)
					var q:=wall_point(side,axis,end,height*levels[j],outward)
					var r:=wall_point(side,axis,end,height*levels[j+1],outward)
					var s:=wall_point(side,axis,start,height*levels[j+1],outward)
					var tip:=wall_point(side,axis,start+4+sin(i)*1.8,height*(levels[j]+levels[j+1])*.5,maxf(0,outward-.07))
					tri(a,p,q,tip,normal,ICE_COLORS[(j+i)%4],repeat_axis);tri(a,q,r,tip,normal,ICE_COLORS[j+1],repeat_axis)
					tri(a,r,s,tip,normal,ICE_COLORS[j],repeat_axis);tri(a,s,p,tip,normal,ICE_COLORS[(j+2)%5],repeat_axis)
				var low:=wall_point(side,axis,start+1,1.5,.05)
				var mid:=wall_point(side,axis,start+2.7,height*.76,.12)
				var top:=wall_point(side,axis,start+5,height+3.2,1.4)
				a.beam(low,mid,.30,.32,ICE_COLORS[2]);a.beam(mid,top,.19,.22,ICE_COLORS[4])
				a.beam(mid,wall_point(side,axis,start+7,height+.8,.9),.18,.20,ICE_COLORS[3])
			3:
				# Steel pressure hull: curved lobed seam panels, not repeated pillars.
				var levels:=[0.,.18,.42,.61,.82,1.0,1.18]
				for j in 6:
					var offset:float=0.0 if j<=2 else .23*(j-2)
					var p:=wall_point(side,axis,start,height*levels[j],offset)
					var q:=wall_point(side,axis,end,height*levels[j],offset)
					var r:=wall_point(side,axis,end,height*levels[j+1],offset+.17)
					var s:=wall_point(side,axis,start,height*levels[j+1],offset+.17)
					quad(a,p,q,r,s,normal,HULL_COLORS[(j+i%2)%4],repeat_axis)
					if j==0 or j==3:
						a.beam(p,q,.13,.17,HULL_COLORS[3])
				# Radial rib cross-sections support the above-head hull geometry.
				var lower:=wall_point(side,axis,start+.5,.1,.12)
				var middle:=wall_point(side,axis,start+.5,height*.55,.3)
				var upper:=wall_point(side,axis,start+.5,height*1.1,1.25)
				a.beam(lower,middle,.38,.40,HULL_COLORS[1]);a.beam(middle,upper,.4,.43,HULL_COLORS[3])
				a.beam(wall_point(side,axis,start+1.1,height*.66,.32),wall_point(side,axis,end-.8,height*.66,.32),.09,.12,Color("#79b5b1"),true)

static func refinery(a,x:float,z:float,h:float,j:int)->void:
	# Same old solid cylinder footprints, now read as sediment cut by ore mining.
	strata(a,Vector3(x,0,z),5.5,1.04,float(j+2))
	strata(a,Vector3(x,.5,z),3.75,h,float(j+5))
	var x2:=x+signf(x)*6.3
	strata(a,Vector3(x2,0,z+2.7),1.7,6.0,float(j+8))
	# Structural shafts and ore extraction face sit above the physical base.
	var front:=Vector3(x,0,z+3.82)
	a.box(front+Vector3(0,2.2,.03),Vector3(3.3,3.4,.22),Color("#323437"))
	a.box(front+Vector3(0,2.7,.16),Vector3(2.6,.35,.12),Color("#efa85c"),Vector3.ZERO,true)
	a.beam(Vector3(x-2.6,h+.55,z),Vector3(x+2.2,h+2.5,z-1.2),.58,.8,Color("#a18563"))
	a.beam(Vector3(x-2.6,h+.55,z),Vector3(x-3.6,h-2.3,z-1.7),.53,.6,Color("#67534b"))
	for i in range(3):
		var px:float=x+(i-1)*1.45
		a.pillar(Vector3(px,h+1.8+i*.44,z),Vector3(.8,2.5+i*.65,.9),Color("#ae845d"),Vector3(0,.23*i,.2*(i-1)),true)
	a.beam(Vector3(x2,5.6,z+2.7),Vector3(x,5.6,z+2.7),.43,.5,Color("#9a754a"))

static func petal(a,origin:Vector3,direction:Vector3,length:float,width:float,col:Color)->void:
	var tip:=origin+direction.normalized()*length
	var mid:=origin.lerp(tip,.55)+Vector3.UP*.14*length
	var lateral:=direction.cross(Vector3.UP).normalized()*width
	if lateral.length()<.001:lateral=Vector3.RIGHT*width
	var p:=mid+lateral
	var q:=mid-lateral
	var ridge:=mid+Vector3.UP*.28*width
	tri(a,origin,p,ridge,Vector3.UP,col);tri(a,p,tip,ridge,Vector3.UP,col.lightened(.13))
	tri(a,tip,q,ridge,Vector3.UP,col);tri(a,q,origin,ridge,Vector3.UP,col.lightened(.09))

static func plant(a,p:Vector3,s:float,seed:float)->void:
	var top:=p+Vector3(.34*sin(seed),3.0*s,.25*cos(seed))
	var mid:=p.lerp(top,.42)+Vector3(.22*s,0,0)
	a.beam(p,mid,.20*s,.24*s,ICE_COLORS[0]);a.beam(mid,top,.14*s,.17*s,ICE_COLORS[1])
	for k in 5:
		var t:=TAU*k/5.0+seed
		var d:=Vector3(cos(t),.3+.18*(k%2),sin(t))
		var origin:=p.lerp(top,.38+.11*(k%3))
		var leaf:=origin+d*1.25*s
		a.beam(origin,leaf,.075*s,.077*s,ICE_COLORS[2])
		petal(a,leaf,d+Vector3(0,.6,0),1.3*s,.38*s,ICE_COLORS[2+k%3])
		a.pillar(leaf+Vector3(0,.34*s,0),Vector3(.34*s,.88*s,.34*s),ICE_COLORS[4],Vector3(.12*sin(t),t,.18*cos(t)),true)
	a.pillar(top+Vector3(0,.30*s,0),Vector3(.56*s,1.35*s,.56*s),ICE_COLORS[4],Vector3(.17,seed,.09),true)

static func greenhouse(a,cx:float,z:float,radial:bool)->void:
	# Never make the blocked planter look like a freely accessible walkway.
	if radial:
		strata(a,Vector3(cx,0,z),6.85,1.24,1.5,ICE_COLORS)
		a.pillar(Vector3(cx,1.27,z),Vector3(12.65,.23,12.65),ICE_COLORS[2])
		for i in 6:
			var t:=TAU*i/6.0
			var base:=Vector3(cx+cos(t)*5.3,1.34,z+sin(t)*5.3)
			var mid:=Vector3(cx+cos(t)*3.4,5.7+i%2*.7,z+sin(t)*3.4)
			var top:=Vector3(cx+cos(t)*.6,10.7,z+sin(t)*.6)
			a.beam(base,mid,.34,.38,ICE_COLORS[1]);a.beam(mid,top,.24,.28,ICE_COLORS[4])
			a.beam(mid,mid+Vector3(-sin(t)*2.1,1.2,cos(t)*2.1),.16,.18,ICE_COLORS[2])
			plant(a,base.lerp(Vector3(cx,1.34,z),.30),1.12,t)
		plant(a,Vector3(cx,1.38,z),2.30,3.4)
		a.box(Vector3(cx,2.2,z+6.82),Vector3(6,.72,.2),Color("#263b40"))
	else:
		a.box(Vector3(cx,.54,z),Vector3(12.8,1.08,14.8),ICE_COLORS[0])
		a.box(Vector3(cx,1.10,z),Vector3(12.4,.18,14.4),ICE_COLORS[2])
		# Tapered asymmetrical leaf ribs, not regular metal hoops.
		for i in 5:
			var zz:float=z-6.0+i*3.0
			var stem:=Vector3(cx-5.6,1.18,zz)
			var m:=Vector3(cx-4.0,5.0+1.2*sin(i),zz+.3)
			var top:=Vector3(cx+.8,10.5+.8*cos(i*1.2),zz+.7)
			var right:=Vector3(cx+5.7,1.18,zz-.25)
			var rm:=Vector3(cx+4.3,4.7+.5*i,zz)
			a.beam(stem,m,.32,.42,ICE_COLORS[1]);a.beam(m,top,.21,.28,ICE_COLORS[3])
			a.beam(top,rm,.22,.3,ICE_COLORS[4]);a.beam(rm,right,.32,.40,ICE_COLORS[2])
			a.beam(m,m+Vector3(1.2,1.9,1.1),.14,.15,ICE_COLORS[2])
			plant(a,Vector3(cx+(-2.8 if i%2==0 else 2.8),1.2,zz),1.05+.12*(i%3),float(i)*.83)
		a.box(Vector3(cx,2.2,z+7.3),Vector3(5.9,.72,.24),Color("#263b40"))
		a.box(Vector3(cx,1.46,z+7.3),Vector3(8.4,.14,.22),ICE_COLORS[3],Vector3.ZERO,true)

static func hull_tank(a,x:float,z:float,h:float,d:float)->void:
	# Complete visible cylinder matches the two old physical cylinders.
	a.pillar(Vector3(x,.55,z),Vector3(d+1.5,1.1,d+1.5),HULL_COLORS[0])
	var n:=20;var radius:=d*.5*1.013
	var heights:=[.55,h*.22+.55,h*.43+.55,h*.66+.55,h*.88+.55,h+.55]
	for j in 5:
		for k in n:
			var angle:=TAU*k/n
			var next:=TAU*(k+1)/n
			var p:=Vector3(x+cos(angle)*radius,heights[j],z+sin(angle)*radius)
			var q:=Vector3(x+cos(next)*radius,heights[j],z+sin(next)*radius)
			var r:=Vector3(x+cos(next)*radius,heights[j+1],z+sin(next)*radius)
			var s:=Vector3(x+cos(angle)*radius,heights[j+1],z+sin(angle)*radius)
			var normal:=Vector3(cos((angle+next)*.5),0,sin((angle+next)*.5))
			quad(a,p,s,r,q,normal,HULL_COLORS[(j+k%3)%4],Vector3(-normal.z,0,normal.x))
			if k%4==0:
				a.beam(p,s,.14,.17,HULL_COLORS[3])
	# Narrow pressure bands, pipe couplings and pointed segmented head.
	for yy in [2.,h*.38,h*.72,h+.4]:
		a.pillar(Vector3(x,yy,z),Vector3(d+.24,.22,d+.24),HULL_COLORS[4])
	a.pillar(Vector3(x,h+1.55,z),Vector3(d,2.0,d),HULL_COLORS[1],Vector3.ZERO,true)
	a.pillar(Vector3(x,h+2.65,z),Vector3(3.6,1.6,3.6),HULL_COLORS[3])
	a.box(Vector3(x,3.0,z+d*.51),Vector3(3.4,3.7,.25),Color("#16262b"))
	a.box(Vector3(x,3.3,z+d*.51+.19),Vector3(2.2,.29,.09),Color("#e7a16f"),Vector3.ZERO,true)

static func kiln_shutter(a)->void:
	# A sealed ore crusher/exchange door: one asymmetric vertical seam, not a portal.
	a.box(Vector3(0,5.45,-30.18),Vector3(7.6,8.4,.40),Color("#342f2d"))
	a.box(Vector3(0,5.45,-29.91),Vector3(5.5,7.3,.12),Color("#6a5849"))
	for x in [-2.7,2.7]:
		a.beam(Vector3(x,1.6,-29.75),Vector3(x*.72,8.9,-29.75),.36,.30,Color("#9f7750"))
		a.beam(Vector3(x,8.9,-29.75),Vector3(x*.36,9.56,-29.75),.36,.31,Color("#b39269"))
	for k in range(5):
		var yy:float=2.05+k*1.37
		a.box(Vector3(-1.50,yy,-29.72),Vector3(2.45,.42,.28),Color("#433a33"),Vector3(0,0,-.17))
		a.box(Vector3(1.45,yy+.32,-29.72),Vector3(2.45,.42,.28),Color("#433a33"),Vector3(0,0,.17))
	a.box(Vector3(0,5.5,-29.54),Vector3(.27,6.65,.12),Color("#f0a860"),Vector3.ZERO,true)
	for side in [-1.,1.]:
		a.beam(Vector3(side*6.4,1.1,-33.7),Vector3(side*7.0,8.9,-33.7),1.6,.6,Color("#a88667"))
		a.beam(Vector3(side*7.0,8.9,-33.7),Vector3(side*3.7,13.0,-34.1),1.1,.65,Color("#73513b"))

static func seed_capsule(a)->void:
	# An elongated botanical seed casing, structurally and visually distinct
	# from the industrial locks. Behind it is the unchanged solid archive.
	var z:=-29.94
	var top:=Vector3(0,9.85,z)
	var low:=Vector3(0,1.8,z)
	var left:=Vector3(-3.55,5.7,z)
	var right:=Vector3(3.55,5.7,z)
	var center:=Vector3(0,5.75,z+.26)
	tri(a,top,left,center,Vector3.BACK,ICE_COLORS[1]);tri(a,left,low,center,Vector3.BACK,ICE_COLORS[2])
	tri(a,low,right,center,Vector3.BACK,ICE_COLORS[1]);tri(a,right,top,center,Vector3.BACK,ICE_COLORS[3])
	for side in [-1.,1.]:
		var mid:=Vector3(side*2.48,5.5,z+.12)
		a.beam(low,mid,.29,.35,ICE_COLORS[4]);a.beam(mid,top,.29,.35,ICE_COLORS[4])
		a.beam(Vector3(0,4.3,z+.30),Vector3(side*1.8,7.15,z+.16),.19,.19,Color("#d2f2dc"),true)
		a.beam(Vector3(side*6.7,1.4,-33.9),Vector3(side*5.7,6.8,-33.9),.51,.58,ICE_COLORS[1])
		a.beam(Vector3(side*5.7,6.8,-33.9),Vector3(side*3.9,10.8,-33.9),.34,.40,ICE_COLORS[4])
	a.beam(low+Vector3(0,.4,.34),top-Vector3(0,1.0,-.34),.16,.18,Color("#99eddd"),true)

static func install(world:Node3D,index:int)->void:
	if not index in [1,2,3]:return
	var a=ART.Assembly.new()
	var root:=Node3D.new();root.name="ReforgeForeground";root.set_meta("sector",index);root.set_meta("non_gameplay",true)
	world._generated.add_child(root)
	var side_h:float=[0.,6.,7.3,9.][index]
	for side in [-1.,1.]:
		wall(a,side,0,side_h,index)
		wall(a,side,1,5. if side>0 else 6.,index)
	match index:
		1:
			for side in [-1.,1.]:
				for j in 3:
					if side<0 and j==0:continue
					refinery(a,side*28,[23.8,3.,-19.5][j],[10.6,15.3,12.5][j]+(1.9 if side>0 else 0.),j)
			kiln_shutter(a)
		2:
			for side in [-1.,1.]:
				for z in [21.5,-15.0]:
					greenhouse(a,side*26.1,z,side>0 and z>0)
			seed_capsule(a)
		3:
			for side in [-1.,1.]:
				hull_tank(a,side*27,3.6,16.8+(2.2 if side>0 else 0.),9.4)
	a.finish(root,world.graphics_profile=="performance",ART.STEMS[index])
	for node:MeshInstance3D in root.get_children():
		var mat:=node.material_override as StandardMaterial3D
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED # authored thin wall/leaf membranes
	root.set_meta("triangles",a.triangles+a.signal_triangles)
	world._counts["reforge_foreground_triangles"]=a.triangles+a.signal_triangles
	world._counts["reforge_foreground_draws"]=root.get_child_count()

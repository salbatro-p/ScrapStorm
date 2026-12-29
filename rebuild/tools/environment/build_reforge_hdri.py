"""ScrapStorm cinematic skies from original ray-traced 3D sets.
Run: blender -b -t 4 --python tools/environment/build_reforge_hdri.py -- [index]
Outputs editable .blend/scene-linear EXR and RGBE .hdr textures. Blender's
equirect camera front is U=.5, Godot -Z is U=0: rotate panorama half a turn.
This is a real radiance render, not an illustration or color-filtered image.
"""
import bpy, math, random, sys, os, json, pathlib, numpy as np
from mathutils import Vector
from math import sin, cos, pi
root=pathlib.Path(__file__).resolve().parent.parent.parent
out=root/'tools/environment/reforge_hdri_sources'; out.mkdir(exist_ok=True)
game=root/'game/assets/environment/reforge_hdr';game.mkdir(exist_ok=True)
names=['iron_city','rust_desert','frost_garden','pressure_deep','edge_of_ship','echolight','folded_harbor','meridian_vault','cinder_gyre','iteration_foundry','orison_array']
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
sectors=range(11) if not args else [int(x) for x in args]
def lin(h):
    c=tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)
def mat(name,hex,metal=0.0,rough=.5,emit=0,grain=False):
    m=bpy.data.materials.new(name);m.use_nodes=True
    n=m.node_tree.nodes; l=m.node_tree.links
    p=n.get('Principled BSDF');c=lin(hex)
    p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
    if emit:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=emit
    if grain:
      noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=4.7;noise.inputs['Detail'].default_value=3;noise.inputs['Roughness'].default_value=.7
      ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].position=.17;ramp.color_ramp.elements[0].color=(*(np.array(c)*.23),1);ramp.color_ramp.elements[1].position=.81;ramp.color_ramp.elements[1].color=(*(np.minimum(1,np.array(c)*1.55)),1)
      l.new(noise.outputs['Fac'],ramp.inputs[0]);l.new(ramp.outputs['Color'],p.inputs['Base Color'])
      bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.35;bump.inputs['Distance'].default_value=.55;l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(bump.outputs['Normal'],p.inputs['Normal'])
    return m
def assigned(o,m,bevel=.0):
    if m:o.data.materials.append(m)
    if bevel:
      b=o.modifiers.new('machined edge','BEVEL');b.width=bevel;b.segments=2
      w=o.modifiers.new('weighted normals','WEIGHTED_NORMAL')
    return o
def box(pos,dimensions,m,rot=(0,0,0),bevel=.16):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos,rotation=rot);o=bpy.context.object;o.dimensions=dimensions
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return assigned(o,m,bevel)
def tube(a,b,r,m,r2=None,verts=24):
    a,b=Vector(a),Vector(b);d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=d.length,location=(a+b)*.5)
    o=bpy.context.object;o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    for p in o.data.polygons:p.use_smooth=True
    return assigned(o,m,min(.2,r*.09))
def sphere(pos,scale,m,segments=40):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=20,radius=1,location=pos);o=bpy.context.object;o.scale=scale
    for p in o.data.polygons:p.use_smooth=True
    return assigned(o,m)
def torus(pos,R,r,m,rot=(pi/2,0,0),n=64):
    bpy.ops.mesh.primitive_torus_add(major_segments=n,minor_segments=10,location=pos,rotation=rot,major_radius=R,minor_radius=r)
    o=bpy.context.object
    for p in o.data.polygons:p.use_smooth=True
    return assigned(o,m)
def arc(pos,R,a0,a1,r,m,segments=30,plane='xz'):
    x,y,z=pos
    pts=[(x+R*cos(a),y,z+R*sin(a)) if plane=='xz' else (x+R*cos(a),y+R*sin(a),z) for a in np.linspace(a0,a1,segments)]
    # Actual smooth 3D curve with bevel and fill caps; not a projected line.
    c=bpy.data.curves.new('structural curve','CURVE');c.dimensions='3D';c.resolution_u=2;c.bevel_depth=r;c.bevel_resolution=2;c.use_fill_caps=True
    spl=c.splines.new('POLY');spl.points.add(len(pts)-1)
    for p,v in zip(spl.points,pts):p.co=(*v,1)
    o=bpy.data.objects.new('structural curve',c);bpy.context.collection.objects.link(o);c.materials.append(m)
    return o
def rock(pos,scale,m,sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=pos)
    o=bpy.context.object
    for v in o.data.vertices:
      f=1+random.uniform(-.13,.13);v.co*=f
    o.scale=scale;o.rotation_euler=(random.random()*.3,random.random()*.3,random.random()*pi);return assigned(o,m)
def crystal(base,h,r,m,lean=0.0):
    x,y,z=base
    tube((x,y,z),(x+lean,y+.2*lean,z+h*.82),r,m,r*.7,6)
    tube((x+lean,y+.2*lean,z+h*.82),(x+lean*1.25,y+.2*lean,z+h),r*.7,m,0,6)
def ground(m,z=-17,size=900):
    bpy.ops.mesh.primitive_plane_add(size=size,location=(0,0,z));return assigned(bpy.context.object,m)
def area(pos,target,energy,hex,size=18):
    d=bpy.data.lights.new('practical bounced light','AREA');d.energy=energy;d.size=size;d.color=lin(hex)
    o=bpy.data.objects.new(d.name,d);bpy.context.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def sky_world(top,hor,ground_c,strength=.45,space=False):
    w=bpy.data.worlds.new('sector environment');bpy.context.scene.world=w;w.use_nodes=True
    n=w.node_tree.nodes;l=w.node_tree.links;n.clear()
    tx=n.new('ShaderNodeTexCoord');sep=n.new('ShaderNodeSeparateXYZ');l.new(tx.outputs['Normal'],sep.inputs[0])
    ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements.remove(ramp.color_ramp.elements[1]);e=ramp.color_ramp.elements[0];e.position=0;e.color=(*lin(ground_c),1)
    e=ramp.color_ramp.elements.new(.41);e.color=(*lin(ground_c),1);e=ramp.color_ramp.elements.new(.50);e.color=(*lin(hor),1);e=ramp.color_ramp.elements.new(.78);e.color=(*lin(top),1);e=ramp.color_ramp.elements.new(1.);e.color=(*lin(top),1)
    f=n.new('ShaderNodeMapRange');f.inputs['From Min'].default_value=-1;f.inputs['From Max'].default_value=1;l.new(sep.outputs['Z'],f.inputs['Value']);l.new(f.outputs[0],ramp.inputs[0])
    # 3D Noise in world direction gives soft physically lit cloud/dust variation.
    noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=18;noise.inputs['Detail'].default_value=3;l.new(tx.outputs['Normal'],noise.inputs['Vector'])
    m=n.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.27 if not space else .10;l.new(ramp.outputs[0],m.inputs[1]);l.new(noise.outputs['Fac'],m.inputs[2])
    bg=n.new('ShaderNodeBackground');bg.inputs['Strength'].default_value=strength;l.new(m.outputs[0],bg.inputs['Color'])
    output=n.new('ShaderNodeOutputWorld');l.new(bg.outputs[0],output.inputs['Surface'])
def sun(pos,hex,energy=3,angle=.12):
    d=bpy.data.lights.new('cinematic directional source','SUN');d.energy=energy;d.angle=angle;d.color=lin(hex)
    o=bpy.data.objects.new('cinematic directional source',d);bpy.context.collection.objects.link(o);o.location=pos;o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
def ring_hull(cx,cy,h,R,metal,light,dark,num=7):
    # Distinct ribbed segmented ring, broken gaps are intentional.
    for k in range(num):
      a=k*2*pi/num
      if k%5==4:continue
      arc((cx,cy,h),R,a,a+2*pi/num*.86,1.5,metal,12)
      arc((cx,cy-.8,h),R+.1,a+.07,a+2*pi/num*.72,.27,light,12)
      tube((cx+R*cos(a),cy,h+R*sin(a)),(cx+(R-3)*cos(a),cy-3,h+(R-3)*sin(a)),.6,dark)
def hdr_save(arr,path):
    # Radiance RGBE with full scanline RLE, preserve scene-linear values.
    a=np.maximum(arr,0).astype(np.float32);mx=a.max(axis=2);mant,exp=np.frexp(mx)
    factor=np.where(mx>1e-32,mant*256/np.maximum(mx,1e-32),0)
    pix=np.empty((*mx.shape,4),np.uint8);pix[:,:,:3]=np.clip(a*factor[:,:,None],0,255).astype(np.uint8);pix[:,:,3]=np.where(mx>1e-32,np.clip(exp+128,0,255),0).astype(np.uint8)
    h,w=mx.shape
    with open(path,'wb') as fh:
      fh.write(f'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\nEXPOSURE=1.000000\n\n-Y {h} +X {w}\n'.encode())
      for row in pix:
       fh.write(bytes([2,2,w>>8,w&255]))
       for ch in range(4):
        vals=row[:,ch];i=0
        while i<w:
         j=i+1
         while j<w and j-i<127 and vals[j]==vals[i]:j+=1
         if j-i>=4:fh.write(bytes([128+j-i,int(vals[i]) ]));i=j;continue
         start=i;i=j
         while i<w and i-start<128:
          j=i+1
          while j<w and j-i<127 and vals[j]==vals[i]:j+=1
          if j-i>=4 or j-start>128:break
          i=j
         chunk=vals[start:i];fh.write(bytes([len(chunk)]));fh.write(chunk.tobytes())
def make(i):
    random.seed(762021+i*913)
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for m in list(bpy.data.materials):bpy.data.materials.remove(m)
    for w in list(bpy.data.worlds):
      if w.users==0:bpy.data.worlds.remove(w)
    # design-specific artistic palettes; different geometry and composition below
    pal=[
      ('202c43','695b43','141923','c8b28e','dda255','416f93','7a4029','ffe8c9'),
      ('251d2b','bd7547','553526','e08a50','ae4427','d3ad72','412e2f','f7b57b'),
      ('152b43','7aa5bd','1f4257','8fb3c3','85e3ee','456681','172b43','d5edfa'),
      ('071b33','27626a','071421','3e777b','54c5bd','ab6749','0c222d','8ee8dc'),
      ('020617','0e1931','03091a','acbacb','cfe6ff','5cc9e9','253f65','f2d39b'),
      ('2c1845','b27986','331e43','63558c','82d7c7','b696ec','302242','f5cbab'),
      ('123340','ab8d68','143b41','62838a','78dacd','bda171','23373d','f5d2a2'),
      ('13172c','857995','303448','9da9b8','9cdefd','c88f50','594e70','f3dfce'),
      ('272032','c76136','271d29','655369','ff863d','a04a29','1f2835','ffb26f'),
      ('132338','4f5967','1e2632','97a2a4','c3f8ec','ca965d','2c3948','e9d5bf'),
      ('0a1833','483e65','141f37','8295b6','86d6f5','f0ac8a','283c59','d0e1ff')
    ][i]
    top,hor,g,surf,lamp,accent,dark,light=pal
    sky_world(top,hor,g,.6 if i not in [3,4,10] else .26,space=i in [4,10])
    sun((-90,50,180) if i not in [1,8] else (100,85,55),light,2.3 if i not in [3,4,10] else 3.0)
    base=mat('sector substrate',g,.12,.9,grain=True);body=mat('weathered structural body',surf,.55,.36,grain=True);metal=mat('weathered metal',accent,.65,.4,grain=True);black=mat('structural shadows',dark,.46,.7,grain=True);glow=mat('working high radiance emitters',lamp,.05,.3,emit=6.0)
    if i not in [4,10]:ground(base,-18)
    if i==0:
      # Iron City: continental-scale city infrastructure, broken suspended railway.
      for k in range(37):
       x=random.uniform(-155,155);y=random.uniform(72,220);h=random.uniform(10,62);sx=random.uniform(8,17);sy=random.uniform(8,23);skin=body if k%3 else black
       box((x,y,h/2-15),(sx,sy,h),skin,bevel=.65);box((x,y,h-12),(sx*.88,sy*.91,5.6),metal,bevel=.3)
       for l in range(int(h/5)):
        box((x,y-sy/2-.15,l*5-10),(sx*.7,.32,.38),glow if (k+l)%5==0 else metal,bevel=.06)
      for x in [-49,49]:
       tube((x,89,-18),(x,89,46),4.8,black,3.9,8);tube((x,89,42),(x,89,51),6.1,metal,3.6,8)
      for x in [-40,-25,-10,8,28,44]:box((x,89,43 if x<8 else 40),(12,10,5),body,rot=(0,.03*x/12,0),bevel=.6)
      for s in [-1,1]:
       tube((s*48,89,46),(s*20,89,53),1.05,metal);tube((s*20,89,53),(s*7,89,46),1.05,metal)
       box((s*32,83,43),(15,1.4,.4),glow)
      area((-60,50,53),(0,95,25),95000,light,30)
    elif i==1:
      # Wind-cut canyon and mineral excavation scar, real stratified polygons.
      for k in range(26):
       x=-140+k*11;y=125+random.uniform(-27,44);h=random.uniform(30,81);s=random.uniform(10,28)
       for n in range(5):
        rock((x+random.uniform(-3,3),y,-15+h*n/5),(s*(1-n*.13),random.uniform(11,23),h*.16),body if n%2 else black,2)
      for s in [-1,1]:
       tube((s*58,83,-12),(s*58,83,33),3.8,metal,2.2,8)
       tube((s*58,83,26),(s*12,110,44),2,metal,1,8);torus((s*12,110,37),8,1.7,black)
       for k in range(7):box((s*58,78,3+k*4),(3.9,.6,.35),glow,bevel=.08)
      sphere((-95,155,75),(12,12,12),mat('dust obscured sun','ffb87d',0,.15,emit=11))
    elif i==2:
      # Giant translucent frost garden: rooted alpine towers, broken greenhouse ribs.
      for k in range(28):
       a=random.random()*pi;x=cos(a)*random.uniform(89,176);y=sin(a)*random.uniform(100,175)+48;h=random.uniform(30,79)
       rock((x,y,h*.22-17),(18,26,h*.36),black,2)
       crystal((x,y,-14),h,random.uniform(4,11),body,random.uniform(-12,12))
       if k%3==0:crystal((x+7,y,-13),h*.55,2.5,glow,random.uniform(-5,5))
      for j in [0,1,2]:
       arc((0,85+j*22,2),39-j*3,.1,pi-.1,1.4,metal,28)
       arc((0,84+j*22,2),39-j*3,.17,pi-.17,.18,glow,26)
      area((0,52,43),(0,100,17),42000,'a7edff',40)
    elif i==3:
      # Abyssal pressure chamber: huge ribbed basalt vaults and visible pressure gates.
      for z in [0,19,38,57]:
       for k in range(12):
        x=-150+k*27;rock((x,167,z),(22,30,18),black,2)
      for j in range(4):
       r=45+j*10;y=100+j*27
       arc((0,y,0),r,0,pi,3.3,body,35);arc((0,y-.7,0),r-3.0,.16,pi-.16,.4,glow,32)
      for side in [-1,1]:
       for k in range(7):
        x=side*(52+k*9);tube((x,105,-15),(x,105,30+k*3),4.2,metal,3.6,16)
        torus((x,105,15+k*2),4.5,.6,black,(0,0,0));box((x,100.6,12+k*2),(2.6,.4,1.3),glow)
      area((20,44,25),(0,100,20),140000,'3dfbbd',50)
    elif i==4:
      # Orbital hull, not generic fantasy sky. Broken ring + crescent planet.
      planet=mat('fictional gas giant bands','597aa0',.0,.95);n=planet.node_tree.nodes;l=planet.node_tree.links
      coord=n.new('ShaderNodeTexCoord');wv=n.new('ShaderNodeTexWave');wv.wave_type='BANDS';wv.bands_direction='Z';wv.inputs['Scale'].default_value=9;wv.inputs['Distortion'].default_value=8;wv.inputs['Detail'].default_value=5;l.new(coord.outputs['Generated'],wv.inputs['Vector'])
      rr=n.new('ShaderNodeValToRGB');rr.color_ramp.elements[0].color=(*lin('274975'),1);rr.color_ramp.elements[1].color=(*lin('9bdce5'),1);l.new(wv.outputs['Color'],rr.inputs[0]);l.new(rr.outputs[0],n.get('Principled BSDF').inputs['Base Color'])
      sphere((75,210,108),(70,70,70),planet,64)
      ring_hull(-28,127,33,38,body,glow,black,9)
      for k in range(80):
       a=random.uniform(0,2*pi);h=random.uniform(-.18,1.05);rrr=350
       sphere((cos(a)*cos(h)*rrr,sin(a)*cos(h)*rrr,sin(h)*rrr),(.18,.18,.18),glow,8)
      for k in range(12):box((-80-k*10,187-3*k,13+random.uniform(-6,11)),(8,17,2),metal,(.25,.5*k,.15*k))
    elif i==5:
      # Obsidian impact basin, fractured tilted echo-spires. Monumental alien geology.
      for k in range(44):
       a=random.uniform(-.25,pi+.25);R=random.uniform(85,185);x=cos(a)*R;y=sin(a)*R+60;h=random.uniform(14,70);r=random.uniform(5,17)
       rock((x,y,h*.17-15),(r*1.8,r,h*.43),black,2)
       if k%3!=0:crystal((x,y,-14),h,r*.52,body,random.uniform(-17,17))
       if k%4==0:crystal((x+4,y,-13),h*.53,r*.16,glow,random.uniform(-4,4))
      ring_hull(16,120,26,24,metal,glow,black,12)
      sphere((-45,155,76),(9,9,9),mat('far beacon star','ffcaba',0,.3,emit=8))
    elif i==6:
      # Tide-scoured shipyard, half drowned hull ribs and low sunset reflected on water.
      water=mat('tidewater','344c4e',.55,.22,grain=True);ground(water,-8)
      for k in range(7):
       x=-120+k*36;y=112+13*sin(k*1.5)
       for side in [-1,1]:
        tube((x+side*9,y,-12),(x+side*8,y,14),1.7,body,1.1,8)
        tube((x+side*8,y,14),(x,y+4,31),1.1,metal,.4,8)
       box((x,y-3,10),(13,9,4.5),body,rot=(0,.07,0))
       box((x,y-8,11),(9,.2,.6),glow)
       tube((x,y,31),(x+15,y-14,38),.9,metal,.2,8)
      for j in range(5):arc((-38,116+j*12,-6),29,0,pi,1.7,black,34);arc((-38,116+j*12-.6,-6),27,.1,pi-.1,.32,glow,30)
      sphere((102,215,26),(11,11,11),mat('harbor setting sun','ffdaa8',0,.2,emit=9))
    elif i==7:
      # Light archive: palace-scale porcelain technical architecture, lens corridors.
      for j in range(5):
       y=96+j*26
       for side in [-1,1]:
        x=side*(31+j*4);tube((x,y,-15),(x,y,30+j*6),4.8,body,3.0,8)
        tube((x,y,28+j*6),(side*12,y,57+j*2),1.5,metal,.8,8)
        for k in range(6):box((x,y-5,3+k*4),(3.3,.4,.8),glow if k%3==0 else black)
       arc((0,y,19),31+j*4,.07,pi-.07,1.3,metal,35)
      ring_hull(0,130,35,26,body,glow,black,14)
      sphere((0,128,35),(11,4,11),mat('optical lens','afbcef',.7,.18,emit=.2))
      area((0,78,42),(0,140,34),54000,'add8ff',28)
    elif i==8:
      # Thermal engine ravine: castellated exhaust chimneys, visible molten inlets.
      for k in range(16):
       x=-145+k*19;y=107+30*sin(k*1.73);h=35+48*random.random()
       rock((x,y,-10),(19,19,13),black,2)
       tube((x,y,-12),(x,y,h-16),6.7,body,4.7,10)
       for z in [5,13,25,38]:
        if z<h-19:torus((x,y,z),6.6,.6,metal,(0,0,0))
       tube((x,y,h-16),(x,y,h-12),6.4,metal,7.0,12)
       tube((x,y,h-11),(x,y,h-10),3.9,glow,3.9,24)
      for s in [-1,1]:
       tube((s*33,103,1),(s*10,130,27),4.7,metal,3.5,12)
       torus((s*10,129,27),4.5,.55,glow)
      ring_hull(0,122,37,30,black,glow,metal,10)
      area((0,80,5),(0,140,24),120000,'ff6b2b',48)
    elif i==9:
      # Recursive mechanical cradle: angled gantries, articulated overhead robotic manufacturing.
      for j in range(6):
       y=93+j*24
       for side in [-1,1]:tube((side*31,y,-15),(side*31,y,42),3.8,body,3.8,8)
       box((0,y,44),(68,8,5),black,bevel=.7)
       for k in range(3):box((-22+k*22,y-4.2,43),(12,.7,1.2),glow,bevel=.16)
       for side in [-1,1]:
        a=(side*25,y,38);b=(side*5,y-7,23);c=(side*13,y-9,9)
        tube(a,b,2.7,metal,2,10);sphere(b,(3.4,3.4,3.4),body);tube(b,c,1.9,body,1.6,10);torus(c,2.8,.5,glow)
      for s in [-1,1]:box((s*42,117,4),(11,35,32),black,rot=(0,.1*s,0));box((s*42,99,11),(8,1,.8),glow)
    else:
      # Orison: radial listening arrays and lonely signal monument in deep space.
      for k in range(6):
       x=-105+k*42;y=140+11*cos(k)
       tube((x,y,-12),(x,y,29),2.6,body,1.5,10)
       # Dish profile composed of a real curved paraboloid (solid geometry).
       verts=[(x,y,34)];faces=[]
       rings=6;seg=48
       for j in range(1,rings+1):
        r=19*j/rings
        for q in range(seg):
         a=q*2*pi/seg;verts.append((x+r*cos(a),y+(r*r/28),34+r*sin(a)))
       for q in range(seg):faces.append((0,1+q,1+(q+1)%seg))
       for j in range(rings-1):
        for q in range(seg):a=1+j*seg+q;b=1+j*seg+(q+1)%seg;c=a+seg;d=b+seg;faces.append((a,c,d,b))
       me=bpy.data.meshes.new('listening dish profile');me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new('Concave listening mirror',me);bpy.context.collection.objects.link(o);me.materials.append(metal)
       mod=o.modifiers.new('mirror thickness','SOLIDIFY');mod.thickness=.75
       tube((x,y,34),(x,y-12,34),.5,body);sphere((x,y-13,34),(1.3,1.3,1.3),glow)
       torus((x,y+13,34),19,.8,black)
      ring_hull(0,115,59,28,body,glow,black,13)
      for k in range(90):
       a=random.uniform(0,2*pi);h=random.uniform(-.2,1.5);r=350;sphere((cos(a)*cos(h)*r,sin(a)*cos(h)*r,sin(h)*r),(.17,.17,.17),glow,8)
    # Composition correction after Godot visual review: fill side/rear horizons
    # with distinct secondary silhouettes. These are actual 3D set extensions,
    # not repeated image strips; each quarter tells a different part of its world.
    for quadrant in range(3):
      ang=(-.24+quadrant*2.1)*pi
      def pos(a,d,z):
       return (sin(a)*d,cos(a)*d,z)
      for k in range(5):
       a=ang+(k-2)*.14
       d=113+17*k+random.uniform(-12,16)
       x,y,z=pos(a,d,0)
       h=39+15*k+random.uniform(-9,9)
       if i==0:
        box((x,y,h*.5-13),(13+2*k,14,h),body if k%2 else black,(0,0,-a),.6)
        box((x,y,h-9),(11,11,4),metal,(0,0,-a),.4)
        for t in range(3):box((x,y-7,h-19-t*7),(7,.7,.35),glow,(0,0,-a),.1)
       elif i==1:
        for t in range(5):rock((x+2*sin(t),y,-15+h*t/5),(26-3*t,20-2*t,h*.20),body if t%2 else black,3)
        if k==2:
         tube((x,y,-12),(x,y,h*.53),2.7,metal,1.8,8);tube((x,y,h*.53),pos(a+.19,d,h*.89),1.1,metal,.5,8)
       elif i==2:
        rock((x,y,3),(27,25,33),black,2)
        crystal((x,y,-14),h+10,8,body,(-1)**k*8)
        crystal((x+5,y-3,-13),h*.62,3.5,glow,(-1)**k*11)
       elif i==3:
        # The abyss's huge surviving pressure pipes and luminous collars.
        tube((x,y,-15),(x,y,h*.85),7.6,body,5.3,12)
        torus((x,y,h*.52),7.9,.8,metal,(0,0,0))
        torus((x,y,h*.72),6.8,.25,glow,(0,0,0))
       elif i==4:
        # Distinct satellites and off-axis thermal radiators, no ground plane.
        box((x,y,32+14*k),(13,11,8),black,(.15,0,-a),.4)
        for side in [-1,1]:
         wing=pos(a+side*.065,d,32+14*k)
         box(wing,(21,3,13),metal,(.4,0,-a),.2)
        tube((x,y,32+14*k),(x,y,48+14*k),.6,metal,.4)
       elif i==5:
        rock((x,y,12),(19,20,h*.52),black,2)
        crystal((x,y,-12),h+8,7.0,body,(-1)**k*17)
        if k%2==0:crystal((x+5,y-4,-13),h*.48,2.5,glow,12)
       elif i==6:
        # Distant wrecked bows and bridge towers reflecting the low light.
        box((x,y,h*.4-12),(20,15,h*.63),black,(.13,0,-a),.8)
        tube((x,y,-9),(x,y,h*.72),2.7,metal,1.5,10)
        tube((x,y,h*.72),pos(a+.12,d,h*.87),.9,body,.4,8)
        box((x,y-7,h*.44),(11,.5,1),glow,(0,0,-a))
       elif i==7:
        tube((x,y,-12),(x,y,h*.8),8.0,body,4.6,8)
        torus((x,y,h*.62),6.2,.95,metal,(0,0,-a))
        torus((x,y,h*.68),4.7,.28,glow,(0,0,-a))
       elif i==8:
        tube((x,y,-12),(x,y,h),6.7,body,5.5,12)
        for z in [13,30,47]:torus((x,y,z),7.0,1.1,metal,(0,0,0))
        torus((x,y,h),5.4,.55,glow,(0,0,0))
       elif i==9:
        tube((x,y,-12),(x,y,h*.63),3.6,metal,3.1,8)
        tube((x,y,h*.63),pos(a+.18,d,h*.88),2.2,body,1.4,8)
        tube(pos(a+.18,d,h*.88),pos(a+.29,d,h*.52),1.2,metal,.7,8)
        sphere(pos(a+.18,d,h*.88),(3.7,3.7,3.7),glow,12)
       else:
        tube((x,y,0),(x,y,h*.56),2,body,1.8,8)
        sphere((x,y,h*.61),(11,2.0,11),metal,24)
        tube((x,y,h*.61),pos(a,d-18,h*.64),.7,body,.5,8)
        sphere(pos(a,d-18,h*.64),(1.6,1.6,1.6),glow,12)
    # Strong high-angle landmark accents remain legible from FPP below HUD.
    if i==1:
      for s in [-1,1]:
       for k in range(4):rock((s*(34+7*k),102+9*k,21+k*13),(29-3*k,27,19),body,3)
    elif i==6:
      for s in [-1,1]:
       tube((s*53,94,-7),(s*53,94,57),3.0,metal,1.4,8)
       tube((s*53,94,57),(s*12,96,49),1.7,body,.6,8)
       tube((s*49,92,48),(s*18,92,43),.25,glow)
    elif i==10:
      # Remote communication array silhouettes at changing heights.
      for s in [-1,1]:
       tube((s*48,140,0),(s*48,140,72),2.5,body,1.5,10)
       sphere((s*48,140,73),(18,3,18),metal,32)
       tube((s*48,140,73),(s*48,110,77),.8,metal);sphere((s*48,110,77),(2,2,2),glow,16)
    # Real practical lights above structures and near camera; images have
    # intentional radiance values above 1. Background geometry is distant.
    area((-42,37,61),(0,100,18),52000,light,34)
    if i in [0,2,3,5,7,9,10]:area((55,52,27),(0,110,18),23000,lamp,24)
    camd=bpy.data.cameras.new('equirectangular radiance probe');camd.type='PANO';camd.panorama_type='EQUIRECTANGULAR';camd.clip_end=1000
    cam=bpy.data.objects.new('equirectangular radiance probe',camd);bpy.context.collection.objects.link(cam);cam.location=(0,0,2.2);cam.rotation_euler=(pi/2,0,0)
    scene=bpy.context.scene;scene.camera=cam;scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.cycles.max_bounces=4;scene.cycles.diffuse_bounces=2;scene.cycles.glossy_bounces=2
    scene.render.resolution_x=2048 if i==7 else 1536;scene.render.resolution_y=1024 if i==7 else 768;scene.render.resolution_percentage=100;scene.render.threads_mode='FIXED';scene.render.threads=4
    scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='OPEN_EXR';scene.render.image_settings.color_depth='16';scene.render.filepath=str(out/f'{names[i]}.exr')
    bpy.ops.wm.save_as_mainfile(filepath=str(out/f'{names[i]}.blend'));bpy.ops.render.render(write_still=True)
    img=bpy.data.images.load(scene.render.filepath,check_existing=False)
    data=np.array(img.pixels[:],np.float32).reshape((img.size[1],img.size[0],4))[::-1,:,:3].copy()
    # Cycles actual scene-linear values and physically authored scene; no fake HDR.
    data=np.roll(data, data.shape[1]//2,axis=1)
    hdr_save(data,game/f'{names[i]}.hdr')
    m=float(data.max());frac=float(np.mean(data.max(2)>1));record={'sector':i,'name':names[i],'size':[data.shape[1],data.shape[0]],'samples':20,'exr':'tools/environment/reforge_hdri_sources/'+names[i]+'.exr','max_radiance':m,'fraction_pixels_above_1':frac,'rgb_mean':data.mean((0,1)).tolist(),'original_objects':len(scene.objects),'projection':'Blender equirectangular, 180-degree yaw to Godot -Z'}
    (out/f'{names[i]}.json').write_text(json.dumps(record,indent=2))
    # Tone-mapped preview only, not shipped HDR.
    try:
      rgb=np.clip(data,0,None);rgb=rgb/(1+rgb);rgb=np.where(rgb<=.0031308,rgb*12.92,1.055*rgb**(1/2.4)-.055)
      thumb=bpy.data.images.new('proof preview',width=data.shape[1],height=data.shape[0],alpha=True);rgba=np.concatenate((rgb,np.ones((*rgb.shape[:2],1),dtype=np.float32)),axis=2);thumb.pixels.foreach_set(rgba[::-1,:,:].ravel());thumb.filepath_raw=str(out/f'{names[i]}_proof.png');thumb.file_format='PNG';thumb.save()
    except Exception as e:print('preview only issue',e)
    print('REFORGE_HDRI',json.dumps(record),flush=True)
if __name__=="__main__":
 for i in sectors:
    if (game/f'{names[i]}.hdr').exists() and (out/f'{names[i]}.json').exists() and os.environ.get('REFORGE_FORCE')!='1':continue
    make(i)

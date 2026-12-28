# ScrapStorm · The Last Spark / original Blender actor manufacture
# All geometry and deterministic surface grain authored locally. No third-party models.
# Blender 4.3, metric Z-up source, exported glTF Y-up / -Z forward.
import bpy, math, random, os, json, sys
from mathutils import Vector
from math import sin, cos, pi
from pathlib import Path

OUT=Path(os.environ.get("SCRAP_CHARACTER_OUT",Path(__file__).resolve().parents[2]/"game/assets/characters"))
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
SC=bpy.context.scene
SC.unit_settings.system='METRIC'
SC.unit_settings.scale_length=1
RNG=random.Random(127)
M={}
ROOT=None
CUR=None
JOINTS={}
# sRGB values are supplied via linear transform
def rgb(h):
    h=h.lstrip('#')
    a=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in a)+(1.,)
def paint(name,color,metal=.1,rough=.65,emission=0,grain=False):
    m=bpy.data.materials.new(name); m.diffuse_color=rgb(color); m.use_nodes=True
    nd=m.node_tree.nodes.get("Principled BSDF"); nd.inputs["Base Color"].default_value=rgb(color);nd.inputs["Metallic"].default_value=metal;nd.inputs["Roughness"].default_value=rough
    if emission:
        nd.inputs["Emission Color"].default_value=rgb(color);nd.inputs["Emission Strength"].default_value=emission
    if grain:
        # Tiny manufactured surface-grain atlas, with surface nicks/burnished scratches. 
        # Base color only; material uses physical metallic/roughness channels.
        size=128; im=bpy.data.images.new(name+" Grain",size,size,alpha=False);im.colorspace_settings.name='sRGB'
        c=[int(color.lstrip('#')[i:i+2],16)/255 for i in (0,2,4)]; ar=[]; gen=random.Random(sum(map(ord,name)))
        for j in range(size):
            for i in range(size):
                n=gen.uniform(-.04,.04)+.022*sin(i*.23+j*.07)+.015*cos(i*.049-j*.17)
                d=(i+3*j)%59
                scratch=(.085 if d==0 and gen.random()<.7 else 0)
                ar.extend([max(0,min(1,x+n+scratch)) for x in c]+[1])
        im.pixels.foreach_set(ar);im.pack(); t=m.node_tree.nodes.new("ShaderNodeTexImage");t.image=im
        m.node_tree.links.new(t.outputs['Color'],nd.inputs['Base Color'])
    M[name]=m
    return m
paint("Undersuit ▪ carbon weave","252930",.12,.8,grain=True)
paint("Satin gunmetal","424A53",.65,.43,grain=True)
paint("Milled graphite","1A2530",.70,.41,grain=True)
paint("Glazed ceramic bone","D8D2BC",.26,.43,grain=True)
paint("Oxidized bronze","80614A",.75,.48,grain=True)
paint("Burnt oxide","823D2D",.58,.68,grain=True)
paint("Coral safety enamel","C36B42",.27,.46,grain=True)
paint("Blue steel","35566A",.62,.49,grain=True)
paint("Glacier pale enamel","98BEC0",.28,.4,grain=True)
paint("Ink ceramic","1D3136",.28,.5,grain=True)
paint("Dull brass edge","B29B66",.8,.38,grain=True)
paint("Silver machining","94A0A4",.8,.34,grain=True)
paint("Amber spark","FFB746",.0,.31,2.0)
paint("Warning filament","FF5540",.0,.32,1.7)
paint("Cyan beacon","59FAE9",.0,.32,1.8)
paint("Frost monofilament","A7D6FF",.0,.28,1.35)
paint("Void violet","9175E0",.0,.33,1.3)
paint("Nora woven jacket","5E5444",.06,.85,grain=True)
paint("Nora scarf","B3443A",.0,.85,grain=True)
paint("Nora skin","BA8469",.0,.65,grain=False)
paint("Nora hair","322C30",.0,.75,grain=True)
paint("Sclera","DDD1C5",.0,.53)
paint("Iris","485A54",.0,.4)
paint("Dark glass","111B25",.5,.19)
paint("Flax fabric","82786B",.0,.88,grain=True)
paint("Faded olive","556054",.14,.74,grain=True)
paint("Deep maroon","482929",.18,.7,grain=True)

def material(o,key): 
    o.data.materials.append(M[key]);return o
def put(o,name,mat=None,j=None,smooth=False):
    o.name=name
    if mat: material(o,mat)
    if CUR not in o.users_collection:
        for a in list(o.users_collection):a.objects.unlink(o)
        CUR.objects.link(o)
    if j is None: j=ROOT
    if j:
        # preserve world origin even for nested joints
        bpy.context.view_layer.update(); mw=o.matrix_world.copy();o.parent=j;o.matrix_world=mw
    if smooth and o.type=="MESH":
        for p in o.data.polygons:p.use_smooth=True
    return o
def empty(name,loc=(0,0,0),parent=None):
    o=bpy.data.objects.new(name,None);CUR.objects.link(o);o.location=loc;o.empty_display_size=.055
    if parent:
        bpy.context.view_layer.update();mw=o.matrix_world.copy();o.parent=parent;o.matrix_world=mw
    return o
def jt(name,loc,parent=None):
    o=empty(name,loc,parent or ROOT);JOINTS[name]=o;return o
def bevel(o,w=.02,seg=2):
    if w<=0:return o
    mod=o.modifiers.new("Manufactured fillet","BEVEL");mod.width=w;mod.segments=seg;mod.affect='EDGES';mod.limit_method='ANGLE'
    mo=o.modifiers.new("Weighted surface normals","WEIGHTED_NORMAL");mo.keep_sharp=True;mo.weight=50
    return o
def box(n,loc,dim,mat,j=None,w=.018,rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if rot:o.rotation_euler=rot
    return put(bevel(o,w),n,mat,j,True)
def ell(n,loc,dim,mat,j=None,seg=16,rings=10,rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,radius=1,location=loc);o=bpy.context.object;o.scale=tuple(d/2 for d in dim)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if rot:o.rotation_euler=rot
    return put(o,n,mat,j,True)
def cylinder(n,a,b,r,mat,j=None,r2=None,v=16,bevelw=.008):
    A,B=Vector(a),Vector(b);d=B-A
    bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=r,radius2=r if r2 is None else r2,depth=d.length,location=(A+B)/2)
    o=bpy.context.object;o.rotation_mode='QUATERNION';o.rotation_quaternion=d.to_track_quat('Z','Y');o.rotation_mode='XYZ';return put(bevel(o,bevelw),n,mat,j,True)
def tube(n,pts,r,mat,j=None,v=10):
    # Sweep an actual polygonal hose around sampled centerline, with ring frames.
    P=[Vector(p) for p in pts];vs=[];faces=[]
    for i,p in enumerate(P):
        t=(P[min(i+1,len(P)-1)]-P[max(0,i-1)]).normalized()
        ref=Vector((0,0,1)) if abs(t.z)<.94 else Vector((0,1,0))
        u=t.cross(ref).normalized();w=t.cross(u).normalized()
        for k in range(v):vs.append(p+r*(cos(2*pi*k/v)*u+sin(2*pi*k/v)*w))
    for i in range(len(P)-1):
        for k in range(v):faces.append((i*v+k,i*v+(k+1)%v,(i+1)*v+(k+1)%v,(i+1)*v+k))
    faces.extend([tuple(reversed(range(v))),tuple((len(P)-1)*v+k for k in range(v))])
    return mesh(n,vs,faces,mat,j,True)
def mesh(n,vs,fs,mat,j=None,smooth=False,w=0):
    d=bpy.data.meshes.new(n);d.from_pydata(vs,[],fs);d.update()
    o=bpy.data.objects.new(n,d);CUR.objects.link(o)
    # selection-based smart UV keeps authored meshes texture-compatible without external maps
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    if d.polygons:
        # planar triplanar UV is deterministic and light for polygonal shells
        uv=d.uv_layers.new(name='UVMap')
        for p in d.polygons:
            no=p.normal;axis=max(range(3),key=lambda a:abs(no[a]));axes=[i for i in range(3) if i!=axis]
            for li in p.loop_indices:
                vv=d.vertices[d.loops[li].vertex_index].co
                uv.data[li].uv=(vv[axes[0]]*.8,vv[axes[1]]*.8)
    if w:bevel(o,w)
    return put(o,n,mat,j,smooth)
def profile(n,outline,y0,y1,mat,j=None,w=.012):
    # outline is counterclockwise in x,z; both front and rear surfaces, real volume.
    N=len(outline);vs=[(x,y,z) for y in (y0,y1) for x,z in outline]
    fs=[tuple(range(N)),tuple(reversed(range(N,2*N)))]
    fs.extend((i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N))
    return mesh(n,vs,fs,mat,j,False,w)
def shell(n,rings,mat,j=None,v=16,power=.78,smooth=True,w=0):
    # rings z, radius x, radius y, center x, center y; superelliptic custom body.
    vs=[]; faces=[]
    for ring in rings:
        z,rx,ry,*rest=ring;cx,cy=(rest+[0,0])[:2]
        for i in range(v):
            a=2*pi*i/v;x=cos(a);y=sin(a)
            vs.append((cx+rx*math.copysign(abs(x)**power,x),cy+ry*math.copysign(abs(y)**power,y),z))
    for i in range(len(rings)-1):
        for k in range(v):faces.append((i*v+k,i*v+(k+1)%v,(i+1)*v+(k+1)%v,(i+1)*v+k))
    faces.extend((tuple(reversed(range(v))),tuple((len(rings)-1)*v+k for k in range(v))))
    return mesh(n,vs,faces,mat,j,smooth,w)
def torus(n,loc,major,minor,mat,j=None,axis='Y',seg=24,small=8):
    rot=(pi/2,0,0) if axis=='Y' else (0,pi/2,0) if axis=='X' else (0,0,0)
    bpy.ops.mesh.primitive_torus_add(major_segments=seg,minor_segments=small,location=loc,rotation=rot,major_radius=major,minor_radius=minor)
    return put(bpy.context.object,n,mat,j,True)
def badge(n,loc,size,mat,j=None):
    x,y,z=loc;pts=[]
    for k in range(10):
        a=pi/2+k*pi/5;r=size if k%2==0 else size*.43;pts.append((x+r*cos(a),z+r*sin(a)))
    return profile(n,pts,y,y+.008,mat,j,.002)
def bolt(n,x,y,z,r,j=None,mat="Dull brass edge"):
    return cylinder(n,(x,y-.007,z),(x,y+.015,z),r,mat,j,v=6,bevelw=.002)
def plate(n,cx,cy,cz,rx,rz,depth,mat,j=None,shape=None,w=.012):
    if shape is None:shape=[(-.85,-1),(.65,-1),(1,-.60),(1,.67),(.72,1),(-.73,1),(-1,.62),(-1,-.62)]
    return profile(n,[(cx+x*rx,cz+z*rz) for x,z in shape],cy-depth/2,cy+depth/2,mat,j,w)
def line_plate(n,a,b,rad,mat,j=None):
    return cylinder(n,a,b,rad,mat,j,v=8,bevelw=.001)
def start(name):
    global ROOT,CUR,JOINTS
    CUR=bpy.data.collections.new(name);SC.collection.children.link(CUR)
    ROOT=empty(name+"Rig")
    JOINTS={}
def faceplate(n,head,scale,main,accent,eye,style):
    # coordinates local to head pivot, intended head center z+0.12, face forward +Y.
    h=Vector(head.location); # head parent root; local equals world
    x,y,z=h
    s=scale
    def P(a,b,c):return (x+a*s,y+b*s,z+c*s)
    shell(n+" cranial shell",[(z-.015*s,.108*s,.083*s,x,y),(z+.035*s,.151*s,.123*s,x,y),(z+.15*s,.157*s,.138*s,x,y),(z+.23*s,.12*s,.11*s,x,y),(z+.26*s,.067*s,.064*s,x,y)],main,head,16,.7,True,.006*s)
    outline=[(-.132,-.025),(-.145,.07),(-.115,.155),(-.065,.177),(.065,.177),(.115,.155),(.145,.07),(.132,-.025),(.08,-.055),(-.08,-.055)]
    if style in ("rust","zero"):outline=[(-.14,-.01),(-.154,.09),(-.104,.17),(.07,.187),(.145,.12),(.155,.04),(.08,-.04),(-.08,-.055)]
    plate(n+" visor aperture",x,y+.127*s,z+.087*s,.148*s,.112*s,.033*s,"Milled graphite",head,shape=[(a/.154,(b-.063)/.122) for a,b in outline],w=.008*s)
    # Separate lit iris slits and bevelled cheek guards.
    if style=='silence':
        plate(n+" single optic",x,y+.150*s,z+.124*s,.032*s,.072*s,.014*s,eye,head,w=.003*s)
    else:
        for sig in (-1,1):
            x0=x+sig*.073*s
            shape=[(-1,-.55),(.85,-.75),(1,.15),(.72,.7),(-.86,.85)]
            if sig<0:shape=[(-a,b) for a,b in shape[::-1]]
            plate(n+" luminous optic",x0,y+.153*s,z+.123*s,.044*s,.015*s,.009*s,eye,head,shape,w=.0025*s)
            plate(n+" optic brow",x0,y+.145*s,z+.157*s,.067*s,.019*s,.026*s,accent,head,w=.005*s)
            plate(n+" cheek armor",x+sig*.11*s,y+.132*s,z+.033*s,.040*s,.047*s,.038*s,main,head,w=.006*s)
    plate(n+" respirator lower jaw",x,y+.139*s,z+.012*s,.062*s,.030*s,.035*s,accent,head,w=.007*s)
    for i in range(-2,3):box(n+" jaw slot",P(i*.018,.158,.013),(.009*s,.006*s,.023*s),"Milled graphite",head,.002*s)
    for side in (-1,1):
        p=P(side*.149,0,.115);p1=P(side*.168,0,.115)
        cylinder(n+" sensor ear",p,p1,.055*s,accent,head,v=12,bevelw=.006*s)
        cylinder(n+" ear medallion",p1,P(side*.176,0,.115),.029*s,"Milled graphite",head,v=12,bevelw=.002*s)
    if style in ('captain','zero','rust'):
        for side in (-1,1):
            shell(n+" crest fin",[(z+.16*s,.036*s,.055*s,x+side*.1*s,y-.025*s),(z+.30*s,.030*s,.041*s,x+side*.13*s,y-.025*s),(z+(.42 if style=='captain' else .33)*s,.006*s,.015*s,x+side*.145*s,y-.04*s)],accent,head,8,.6,False,.004*s)
    else:
        plate(n+" brow crown",x,y+.072*s,z+.215*s,.045*s,.039*s,.045*s,accent,head,w=.01*s)

def variant_head(n,head,s,main,accent,eye,style):
    """Each non-player humanoid has an independently designed physical helmet."""
    x,y,z=Vector(head.location)
    def P(a,b,c):return (x+a*s,y+b*s,z+c*s)
    def S(z0,rx,ry,cx=0,cy=0):return (z+z0*s,rx*s,ry*s,x+cx*s,y+cy*s)
    def B(label,c,dim,mat,be=.006,rot=None):return box(n+" "+label,P(*c),tuple(v*s for v in dim),mat,head,be*s,rot)
    def Pl(label,c,rx,rz,dep,mat,shape=None,w=.006):
        return plate(n+" "+label,x+c[0]*s,y+c[1]*s,z+c[2]*s,rx*s,rz*s,dep*s,mat,head,shape,w*s)
    def C(label,a,b,r,mat,r2=None,v=12):return cylinder(n+" "+label,P(*a),P(*b),r*s,mat,head,None if r2 is None else r2*s,v,.003*s)
    if style=="rust":
        # Broad furnace hood, layered refractory jaws, no human-like eye features.
        shell(n+" foundry furnace head",[S(-.015,.13,.102),S(.03,.172,.13),S(.19,.177,.145),S(.265,.13,.13),S(.29,.082,.09)],"Burnt oxide",head,12,.55,False,.008*s)
        Pl("furnace face underplate",(0,.142,.111),.157,.111,.065,"Milled graphite",w=.009)
        Pl("black refractory mouth",(0,.178,.08),.117,.075,.027,"Dark glass",w=.007)
        # wide slit as a single furnace aperture; six heavy ribs break its broad glowing throat
        Pl("refractary inner ember",(0,.196,.08),.107,.062,.015,"Warning filament",w=.004)
        for k in range(6):
            B("cast grille slat",((k-2.5)*.036,.208,.079),(.015,.027,.151),"Milled graphite",.003)
        Pl("angular brow visor",(0,.159,.199),.155,.046,.072,"Oxidized bronze",shape=[(-1,-.8),(.9,-.8),(1,.5),(.70,1),(-.70,1),(-1,.55)],w=.012)
        Pl("heat shield slit",(0,.200,.185),.095,.013,.016,"Warning filament",w=.003)
        for sig in (-1,1):
            Pl("refractory jaw cheek",(sig*.126,.156,.051),.061,.087,.082,"Satin gunmetal",w=.012)
            C("hammer forged temple",(sig*.17,0,.115),(sig*.198,0,.115),.066,accent,v=8)
            C("temple retaining nut",(sig*.198,0,.115),(sig*.210,0,.115),.036,"Milled graphite",v=6)
            C("heat gilled stack",(sig*.105,-.065,.22),(sig*.13,-.067,.323),.038,"Milled graphite",v=8)
            C("cast stack lip",(sig*.13,-.067,.322),(sig*.13,-.067,.336),.046,accent,v=8)
            for yy in (.023,.064): B("temple air slit",(sig*.177,yy,.224),(.019,.018,.035),"Milled graphite",.003)
        bolt(n+" brow serial stud",x,y+.195*s,z+.25*s,.013*s,head,mat="Silver machining")
    elif style=="silence":
        # Pale, narrow funerary mask; black negative apertures, no teeth or normal eyes.
        shell(n+" thin faceless cranium",[S(-.015,.062,.058),S(.05,.105,.091),S(.19,.094,.107),S(.26,.055,.073),S(.285,.015,.035)],"Ink ceramic",head,18,.75,True,.004*s)
        shape=[(-.34,-1),(.34,-1),(.62,-.7),(.93,-.18),(1,.24),(.59,.8),(0,1),(-.61,.82),(-1,.21),(-.88,-.17),(-.6,-.72)]
        Pl("long porcelain mask",(0,.10,.12),.106,.139,.035,"Glacier pale enamel",shape,w=.008)
        # Tall cutout: dark actual sole-eye cavity with narrow blue edge.
        Pl("deep resonator cavity",(0,.124,.132),.038,.093,.016,"Milled graphite",w=.005)
        Pl("single cold slit",(0,.135,.132),.008,.073,.009,"Frost monofilament",w=.002)
        for sig in (-1,1):
            Pl("swept temple plane",(sig*.092,.06,.135),.025,.086,.070,"Ink ceramic",w=.007)
            tube(n+" mask conductive filament",[P(sig*.042,.127,.056),P(sig*.071,.115,.104),P(sig*.062,.116,.17),P(sig*.035,.12,.225)],.005*s,"Satin gunmetal",head,8)
            C("mask retention pin",(sig*.091,.065,.195),(sig*.109,.065,.195),.016,"Dull brass edge",v=8)
            # Two long slender rear antenna prongs stop below existing crest.
            tube(n+" occipital arc",[P(sig*.035,-.075,.16),P(sig*.095,-.11,.23),P(sig*.13,-.095,.265)],.009*s,accent,head,8)
    elif style=="zero":
        # A prototype whose original hero casing has broken away on the right.
        shell(n+" ancient exposed head skeleton",[S(-.02,.10,.08),S(.035,.137,.10),S(.18,.143,.12),S(.247,.10,.087),S(.27,.06,.05)],"Satin gunmetal",head,14,.61,False,.006*s)
        Pl("black original face aperture",(0,.125,.095),.138,.106,.036,"Milled graphite",w=.008)
        # Left fractured original ceramic brow and cheek retained; opposite cavity exposed.
        Pl("fractured left forehead",(-.069,.145,.19),.076,.077,.048,"Glazed ceramic bone",shape=[(-1,-.1),(-1,.64),(-.62,1),(.48,.85),(.82,.26),(.37,-.06),(.71,-.45),(-.03,-1),(-.54,-.47)],w=.009)
        Pl("left surviving eyelid",(-.071,.179,.12),.044,.014,.02,"Void violet",w=.003)
        Pl("left broken cheek",(-.11,.146,.04),.038,.059,.043,"Oxidized bronze",shape=[(-1,-1),(.6,-.75),(1,-.16),(.37,.74),(-.66,1)],w=.006)
        # Right eye is a physically recessed wheel lens, with no eyebrow/cheek.
        torus(n+" exposed right orbital bearing",P(.071,.141,.116),.049*s,.008*s,"Silver machining",head,seg=18)
        C("exposed optic",(.071,.142,.116),(.071,.154,.116),.029,"Void violet",v=12)
        C("central black iris",(.071,.157,.116),(.071,.161,.116),.009,"Dark glass",v=10)
        for k in range(5):
            a=k*pi/2.5; bolt(n+" optic fastener",x+(.071+.04*cos(a))*s,y+.153*s,z+(.116+.04*sin(a))*s,.006*s,head,mat="Dull brass edge")
        for i in range(3):
            tube(n+" exposed face cable",[P(.11,.093,.17-i*.036),P(.145,.099,.16-i*.038),P(.155,.060,.12-i*.036),P(.133,.013,.10-i*.036)],.008*s,"Burnt oxide" if i%2 else "Silver machining",head,8)
        Pl("remnant jaw plate",(0,.135,.005),.07,.028,.035,"Oxidized bronze",shape=[(-1,-.7),(.67,-1),(1,-.15),(.59,.76),(-.9,1)],w=.006)
        for k in range(4):B("ancient jaw rib",((k-1.5)*.028,.160,.012),(.010,.012,.035),"Milled graphite",.002)
        # One broken crown stub and one offset long surviving shard.
        shell(n+" broken crown remnant",[S(.19,.035,.036,-.095,-.023),S(.25,.029,.025,-.115,-.018),S(.325,.006,.013,-.13,-.02)],"Burnt oxide",head,8,.6,False,.005*s)
        shell(n+" missing crown socket",[S(.20,.045,.045,.10,-.025),S(.238,.037,.035,.115,-.02)],"Milled graphite",head,8,.5,False,.004*s)
        B("asymmetric diagnostic engraving",(-.035,.12,.23),(.028,.009,.015),"Warning filament",.003)
    elif style=="captain":
        # Angular officer helm: long gold eyebrow, continuous obsidian face and asymmetric crest.
        shell(n+" command helmet shell",[S(-.015,.109,.088),S(.035,.148,.112),S(.16,.165,.135),S(.235,.135,.124),S(.278,.07,.078)],"Milled graphite",head,16,.53,False,.008*s)
        # visor is single continuous polyline tapering into temples.
        shape=[(-.95,-.20),(-.72,-.78),(.72,-.78),(.98,-.21),(.92,.38),(.54,.92),(-.55,.95),(-1,.43)]
        Pl("one-piece smoked command visor",(0,.133,.113),.155,.077,.052,"Dark glass",shape,w=.010)
        Pl("continuous scanning aperture",(0,.164,.125),.124,.013,.014,"Cyan beacon",shape=[(-1,-.04),(-.82,-.8),(.82,-.8),(1,-.04),(.82,.76),(-.82,.76)],w=.003)
        Pl("swept golden brow plane",(0,.147,.198),.165,.043,.058,"Dull brass edge",shape=[(-1,-.1),(-.77,-.9),(.77,-.9),(1,-.1),(.64,1),(-.65,1)],w=.009)
        Pl("angular lower mask",(0,.151,.031),.095,.057,.044,"Milled graphite",shape=[(-.7,-1),(.7,-1),(1,-.22),(.87,.9),(-.87,.9),(-1,-.22)],w=.008)
        Pl("golden angular chin",(0,.179,.019),.058,.033,.025,"Dull brass edge",shape=[(-.7,-1),(.72,-1),(1,.56),(-1,.56)],w=.005)
        # helmet's ceremonial raised central keel and smaller side command blade (not identical horns).
        shell(n+" ceremonial golden center crest",[S(.22,.052,.061,0,-.02),S(.30,.039,.051,0,-.025),S(.405,.012,.022,0,-.046)],"Dull brass edge",head,10,.57,False,.004*s)
        for sig in (-1,1):
            Pl("temple rank wing",(sig*.145,.019,.171),.038,.082,.092,"Dull brass edge",shape=[(-1,-.72),(.65,-.95),(1,.45),(.18,1),(-.65,.72)],w=.009)
            C("two-stage command receiver",(sig*.145,-.019,.115),(sig*.173,-.019,.115),.038,"Milled graphite",v=12)
            C("receiver cover",(sig*.173,-.019,.115),(sig*.184,-.019,.115),.022,"Dull brass edge",v=10)
    elif style=="erased":
        # Split, dislocated face fragments. One pale remnant is suspended over exposed
        # dark interior and arc wiring, eyes mismatched in height. An unsettling silhouette.
        shell(n+" skeletal cranial cage",[S(-.025,.075,.071),S(.025,.119,.106),S(.165,.144,.12),S(.237,.087,.082)],"Milled graphite",head,12,.64,False,.006*s)
        Pl("left hollow face",(-.057,.103,.092),.08,.107,.043,"Ink ceramic",shape=[(-.9,-1),(.5,-.77),(1,-.15),(.77,.51),(.43,1),(-.55,.82),(-1,.21)],w=.006)
        Pl("fractured porcelain mask left",(-.075,.132,.16),.067,.064,.036,"Glazed ceramic bone",shape=[(-1,-.58),(.22,-1),(.72,-.50),(.19,.03),(1,.50),(.64,.97),(-.54,1),(-1,.44)],w=.007)
        Pl("broken purple eye slit",(-.07,.153,.105),.035,.012,.010,"Void violet",w=.003)
        torus(n+" dislocated void optic",P(.085,.126,.128),.038*s,.008*s,"Burnt oxide",head,seg=14)
        C("exposed pulsing eye",(.085,.126,.128),(.085,.149,.128),.019,"Void violet",v=12)
        for i in range(5):
            tube(n+" exposed face ribbon cable",[P(.022+i*.019,.117,.192),P(.049+i*.018,.142,.16),P(.068+i*.013,.115,.075),P(.07+i*.012,.055,.04)],.005*s,"Silver machining" if i%2 else "Burnt oxide",head,7)
        Pl("offset jaw half",(-.031,.120,-.015),.078,.03,.043,"Oxidized bronze",shape=[(-.9,-.47),(.6,-1),(1,.32),(.45,.68),(-.8,1)],w=.005)
        for k in range(3):C("open jaw link",(-.06+k*.024,.142,.016),(-.06+k*.024,.14,-.029),.008,"Satin gunmetal",v=8)
        shell(n+" shattered skull shard",[S(.13,.027,.032,.13,-.02),S(.23,.023,.025,.15,-.035),S(.31,.006,.017,.19,-.048)],"Burnt oxide",head,7,.60,False,.004*s)
        C("split top locator",(-.074,-.03,.21),(-.14,-.06,.32),.012,"Oxidized bronze",r2=.003,v=7)

def robot_body(spec):
    name=spec['name'];s=spec['s'];w=spec.get('w',1);d=spec.get('d',1);main=spec['main'];accent=spec['accent'];eye=spec['eye'];style=spec.get('style','hero');leg=spec.get('leg',1);arms=spec.get('arms',1)
    # Scale source dimensions while keeping feet centered at z=0.
    def P(x,y,z):return x*s*w,y*s*d,z*s
    def D(x,y,z):return x*s*w,y*s*d,z*s
    head=jt("Head",P(0,0,1.545))
    waist=jt("Torso",P(0,0,.93))
    # independent articulated waist/body nested arms; leg pivots independent
    shell(name+" articulated pelvis",[(.785*s,.137*s*w,.102*s*d),(.85*s,.195*s*w,.124*s*d),(.99*s,.206*s*w,.125*s*d)],"Undersuit ▪ carbon weave",ROOT,16,.76)
    plate(name+" pelvis buckle",0,.128*s*d,.90*s,.095*s*w,.066*s,.043*s,accent,ROOT,w=.012*s)
    plate(name+" pelvis shield",0,.158*s*d,.855*s,.065*s*w,.047*s,.032*s,main,ROOT,w=.008*s)
    for sig in (-1,1):
        plate(name+" hip cuirass",sig*.14*s*w,.07*s*d,.87*s,.073*s*w,.088*s,.09*s,main,ROOT,w=.015*s)
    if style=="silence":
        # Mechanical vertebra column is deliberately narrow. Individual structural
        # rib arcs are separated by hollow spaces instead of a filled chest block.
        shell(name+" resonator spinal column",[(.94*s,.055*s*w,.048*s*d),(1.02*s,.05*s*w,.047*s*d),(1.25*s,.083*s*w,.060*s*d),(1.43*s,.070*s*w,.060*s*d)],"Milled graphite",waist,12,.75)
        for i in range(4):
            zz=(1.055+i*.086)
            width=.10+.025*i
            for sig in (-1,1):
                tube(name+" hollow chest rib",[P(sig*.035,-.025,zz-.028),P(sig*width,-.078,zz),P(sig*(width+.025),.018,zz+.012),P(sig*.11,.085,zz+.023)],.013*s, "Glacier pale enamel" if i%2==0 else "Silver machining",waist,9)
        shell(name+" thin clavicle collar",[(1.35*s,.14*s*w,.062*s*d),(1.43*s,.18*s*w,.073*s*d),(1.46*s,.075*s*w,.065*s*d)],"Ink ceramic",waist,12,.60,False,.006*s)
        # floating narrow energy column at front, distinct aperture and hollow cage
        plate(name+" resonant vertical reactor",0,.108*s*d,1.22*s,.038*s*w,.18*s,.034*s,"Milled graphite",waist,w=.008*s)
        plate(name+" glowing resonant slit",0,.132*s*d,1.22*s,.009*s*w,.14*s,.012*s,eye,waist,w=.004*s)
    elif style=="rust":
        # Boiler belly, heavy cast shoulders and offset armored refractory plates.
        shell(name+" cast furnace underframe",[(.93*s,.13*s*w,.115*s*d),(1.02*s,.203*s*w,.166*s*d),(1.19*s,.245*s*w,.176*s*d),(1.34*s,.245*s*w,.15*s*d),(1.44*s,.105*s*w,.10*s*d)],"Milled graphite",waist,16,.55,False,.011*s)
        for sig in (-1,1):
            shape=[(-1,-.67),(.62,-1),(1,-.4),(.84,.79),(.08,1),(-.82,.68)]
            plate(name+" layered cast furnace wing",sig*.142*s*w,.139*s*d,1.25*s,.123*s*w,.141*s,.095*s,"Burnt oxide",waist,shape,w=.017*s)
            for id_,zz in enumerate((1.14,1.23,1.32)):
                bolt(name+" hex fastener",sig*.215*s*w,.188*s*d,zz*s,.014*s,waist,mat="Silver machining")
            # bracing plate and vent above flanks
            tube(name+" soot-streaked band",[P(sig*.115,.205,1.33),P(sig*.173,.205,1.27),P(sig*.211,.18,1.21)],.012*s,"Oxidized bronze",waist,8)
        plate(name+" boiler access hatch",0,.186*s*d,1.22*s,.097*s*w,.135*s,.080*s,"Milled graphite",waist,w=.012*s)
        plate(name+" inner furnace window",0,.232*s*d,1.22*s,.069*s*w,.101*s,.016*s,"Warning filament",waist,w=.009*s)
        for k in range(5):box(name+" furnace horizontal grate",P(0,.247,1.15+k*.035),D(.16,.021,.015),"Satin gunmetal",waist,.004*s)
        for sig in (-1,1):
            cylinder(name+" side boiler pressure tube",P(sig*.205,-.065,1.13),P(sig*.205,-.063,1.38),.037*s,accent,waist,v=10)
            torus(name+" pressure tube ring",P(sig*.205,-.065,1.37),.038*s,.009*s,"Milled graphite",waist,axis="Z",seg=16)
    elif style in ("erased","zero"):
        # Split armor and exposed mechanical ribs tell the same origin story
        # without making former attempts simple recolors of Saqr.
        shell(name+" exposed inner service trunk",[(.94*s,.10*s*w,.09*s*d),(1.08*s,.13*s*w,.10*s*d),(1.30*s,.185*s*w,.115*s*d),(1.44*s,.108*s*w,.088*s*d)],"Milled graphite",waist,14,.67,False,.004*s)
        sig=-1
        damaged=[(-1,-.65),(-.33,-.89),(.14,-.95),(.35,-.42),(.77,-.56),(1,.10),(.65,.37),(.83,.73),(.23,1),(-.77,.73)]
        plate(name+" surviving shattered cuirass left",-.115*s*w,.125*s*d,1.29*s,.117*s*w,.137*s,.085*s,"Glazed ceramic bone" if style=="zero" else "Ink ceramic",waist,damaged,w=.012*s)
        for i in range(4):
            zz=1.05+i*.066
            tube(name+" exposed right structural rib",[P(.025,.09,zz),P(.115,.14,zz+.015),P(.20,.055,zz+.024),P(.165,-.044,zz+.029)],.018*s,"Silver machining" if i%2==0 else "Oxidized bronze",waist,8)
        for i in range(3):
            tube(name+" ruptured vertical fluid lines",[P(.055+i*.033,.145,1.39),P(.09+i*.033,.17,1.27),P(.10+i*.031,.11,1.12),P(.025+i*.03,.11,1.025)],.011*s,eye if i==1 else "Burnt oxide",waist,8)
        plate(name+" cracked shoulder remnant",.147*s*w,.111*s*d,1.37*s,.084*s*w,.069*s,.050*s,"Burnt oxide" if style=="zero" else "Satin gunmetal",waist,damaged,w=.007*s)
        # Core ring offset, broken dark segmented rails, distinct damaged state.
        cylinder(name+" displaced reactor mount",P(-.016,.137,1.23),P(-.016,.195,1.23),.068*s,"Milled graphite",waist,v=10)
        torus(name+" bent heart cage",P(-.016,.196,1.23),.05*s,.011*s,"Burnt oxide",waist,seg=15)
        cylinder(name+" corrupted inner crystal",P(-.016,.193,1.23),P(-.016,.211,1.23),.036*s,eye,waist,v=9,bevelw=.004*s)
        for k in range(7):
            a=(k-2)*pi/5
            bolt(name+" old reactor retainer",-.016*s*w+.062*s*cos(a),.20*s*d,1.23*s+.062*s*sin(a),.005*s,waist,mat="Silver machining")
        for i in range(4):
            plate(name+" broken edge chip",(-.16+i*.037)*s*w,.17*s*d,(1.36-i*.029)*s,.018*s*w,.006*s,.006*s,"Satin gunmetal",waist,w=.001*s)
    elif style=="captain":
        shell(name+" tapered officer breastplate",[(.94*s,.13*s*w,.10*s*d),(1.05*s,.16*s*w,.13*s*d),(1.26*s,.23*s*w,.14*s*d),(1.4*s,.19*s*w,.125*s*d),(1.445*s,.106*s*w,.087*s*d)],"Milled graphite",waist,20,.62,False,.009*s)
        plate(name+" golden command gorget",0,.13*s*d,1.36*s,.169*s*w,.075*s,.07*s,"Dull brass edge",waist,shape=[(-1,-.4),(-.43,-1),(.43,-1),(1,-.4),(.8,.8),(.26,1),(-.26,1),(-.8,.8)],w=.010*s)
        for sig in (-1,1):
            plate(name+" officer layer overlapping panel",sig*.115*s*w,.143*s*d,1.24*s,.11*s*w,.099*s,.053*s,"Milled graphite",waist,shape=[(-.9,-.5),(.65,-1),(1,-.1),(.7,1),(-.55,.71)],w=.009*s)
            tube(name+" gold tailored breast seam",[P(sig*.046,.184,1.35),P(sig*.18,.167,1.27),P(sig*.145,.143,1.15),P(sig*.052,.14,1.10)],.008*s,"Dull brass edge",waist,8)
        # Command core is an elongated badge of rank rather than a round heart.
        plate(name+" command insignia recess",0,.17*s*d,1.237*s,.056*s*w,.106*s,.04*s,"Dull brass edge",waist,shape=[(-1,.3),(-.35,1),(.35,1),(1,.3),(.66,-.6),(0,-1),(-.66,-.6)],w=.007*s)
        plate(name+" cyan rank crystal",0,.198*s*d,1.249*s,.026*s*w,.066*s,.018*s,eye,waist,shape=[(-1,.3),(-.35,1),(.35,1),(1,.3),(.66,-.6),(0,-1),(-.66,-.6)],w=.004*s)
        for k in range(4):box(name+" rank bars",P(-.157,.178,1.285-k*.027),D(.056,.012,.011),"Dull brass edge",waist,.002*s)
    else:
        shell(name+" ribcage underframe",[(.94*s,.143*s*w,.103*s*d), (1.055*s,.155*s*w,.113*s*d), (1.18*s,.205*s*w,.126*s*d),(1.35*s,.219*s*w,.135*s*d),(1.44*s,.117*s*w,.102*s*d)],"Milled graphite",waist,16,.73,True)
        shell(name+" torso cuirass",[(1.045*s,.152*s*w,.124*s*d),(1.115*s,.188*s*w,.145*s*d),(1.29*s,.242*s*w,.150*s*d),(1.405*s,.196*s*w,.124*s*d),(1.445*s,.105*s*w,.088*s*d)],main,waist,16,.65,False,.008*s)
        for sig in (-1,1):
            plate(name+" offset pectoral armor",sig*.113*s*w,.155*s*d,1.305*s,.102*s*w,.09*s,.055*s,accent if sig==1 else main,waist,shape=[(-.95,-.6),(.65,-1),(1,-.30),(.8,.65),(.35,1),(-.8,.7)],w=.01*s)
            for zz in (1.06,1.093,1.127):
                box(name+" side rib vent",P(sig*.135,.127,zz),D(.10,.027,.014),"Satin gunmetal",waist,.004*s,rot=(0,sig*.12,0))
            for xx,zz in ((.14,1.34),(.17,1.25),(.061,1.18)):
                bolt(name+" brass rivet",sig*xx*s*w,.179*s*d,zz*s,.0082*s,waist)
        cylinder(name+" reactor mount",P(0,.16,1.26),P(0,.209,1.26),.081*s,"Milled graphite",waist,v=12)
        torus(name+" reactor frame",P(0,.215,1.26),.067*s,.012*s,accent,waist)
        cylinder(name+" heart crystal",P(0,.210,1.26),P(0,.225,1.26),.049*s,eye,waist,v=12,bevelw=.004*s)
        for k in range(12):
            a=k*pi/6
            bolt(name+" reactor retainer",.079*s*cos(a),.21*s*d,1.26*s+.079*s*sin(a),.0045*s,waist,mat="Silver machining")
    cylinder(name+" neck bearing",P(0,0,1.43),P(0,0,1.565),.067*s,"Satin gunmetal",waist,v=12)
    torus(name+" bearing collar",P(0,0,1.50),.082*s,.013*s,accent,waist,axis='Z')
    if style=="hero":faceplate(name,head,s*spec.get("head",1),main,accent,eye,style)
    else:variant_head(name,head,s*spec.get("head",1),main,accent,eye,style)
    # Backpack heat sink, side hoses and warning strips. 
    if style!="silence":box(name+" power cell housing",P(0,-.15,1.29),D(.28,.19,.28),"Milled graphite",waist,.025*s)
    else:cylinder(name+" slender rear resonator",P(0,-.11,1.06),P(0,-.11,1.40),.038*s,"Milled graphite",waist,v=12)
    for sig in (-1,1):
        if style!="silence":
            box(name+" heat sink tower",P(sig*.103,-.221,1.29),D(.095,.07,.214),accent,waist,.012*s)
            for k in range(4):box(name+" finned heat spreader",P(sig*.103,-.267,1.214+k*.047),D(.087,.04,.018),"Satin gunmetal",waist,.003*s)
        tube(name+" hydraulic conduit",[P(sig*.106,-.14,1.18),P(sig*.18,-.13,1.13),P(sig*.198,-.06,1.11),P(sig*.16,.013,1.05)],.013*s,"Undersuit ▪ carbon weave",waist,8)
    plate(name+" aft status indicator",0,-.253*s*d,1.29*s,.024*s*w,.070*s,.012*s,eye,waist,w=.004*s)
    # Pose-neutral articulated limbs. Rigid pieces grouped by true pivot empties.
    for sig,side in [(-1,"L"),(1,"R")]:
        a=jt("Arm."+side,P(sig*.249,0,1.38),waist)
        e=jt("Forearm."+side,P(sig*.31,.006,1.145),a)
        hand=jt("Hand."+side,P(sig*.344,.015,.91),e)
        ell(name+" shoulder swivel",P(sig*.245,0,1.37),D(.145,.19,.155),"Satin gunmetal",a,16,8)
        shell(name+" upper arm actuator",[(1.15*s,.063*s*w,.073*s*d,sig*.306*s*w,.004*s),(1.26*s,.067*s*w,.076*s*d,sig*.285*s*w,0),(1.365*s,.078*s*w,.081*s*d,sig*.265*s*w,0)],"Undersuit ▪ carbon weave",a,12,.77)
        shoulder_rx=.105*arms; shoulder_ry=.12*arms
        if style=="silence":shoulder_rx*=.65;shoulder_ry*=.7
        if style=="erased" and sig>0:shoulder_rx*=.52;shoulder_ry*=.55
        if style not in ("silence","erased") or sig<0:
            shell(name+" asymmetric pauldron",[(1.275*s,.075*s*w,.088*s*d,sig*.280*s*w,0),(1.344*s,shoulder_rx*s*w,shoulder_ry*s*d,sig*.292*s*w,0),(1.421*s,shoulder_rx*s*w,shoulder_ry*s*d,sig*.29*s*w,0),(1.48*s,.053*s*w,.070*s*d,sig*.274*s*w,0)],main if side=="L" else accent,a,12,.55,False,.010*s)
        else:
            for k in [-1,1]:cylinder(name+" bare shoulder brace",P(sig*.25,k*.06,1.41),P(sig*.33,k*.04,1.28),.026*s,accent,a,r2=.015*s,v=9)
        plate(name+" shoulder chevron",sig*.292*s*w,.126*s*d,1.38*s,.048*s*w,.030*s,.012*s,eye,a,w=.004*s)
        cylinder(name+" elbow axle",P(sig*.27,.007,1.147),P(sig*.349,.007,1.147),.058*s,"Satin gunmetal",a,v=12)
        shell(name+" forearm body",[(.965*s,.054*s*w,.055*s*d,sig*.338*s*w,.008*s),(1.025*s,.070*s*w,.083*s*d,sig*.332*s*w,.012*s),(1.095*s,.082*s*w,.088*s*d,sig*.317*s*w,.01*s),(1.148*s,.056*s*w,.061*s*d,sig*.31*s*w,.006*s)],"Milled graphite",e,12,.72)
        if style=="silence" or (style=="erased" and sig>0):
            for k in [-1,1]:
                cylinder(name+" exposed lower arm parallel rod",P(sig*.33+k*.04,.048,1.11),P(sig*.346+k*.026,.041,.985),.012*s,"Silver machining",e,v=8,bevelw=.002*s)
            cylinder(name+" wrist inner pulse",P(sig*.34,.06,1.005),P(sig*.34,.06,1.09),.014*s,eye,e,v=8)
        else:
            plate(name+" forearm shield",sig*.329*s*w,.074*s*d,1.052*s,.078*s*w,.087*s,.074*s,main,e,shape=[(-.6,-1),(.52,-1),(1,-.27),(.9,.65),(.48,1),(-.72,.8),(-1,.2)],w=.014*s)
            for k in range(3):box(name+" forearm seam",P(sig*.331,.114,1.009+k*.023),D(.10,.012,.009),accent,e,.002*s)
        if style=='hero' and side=='L':
            for k in range(11):
                a0=sig*.331+.044*((k%6)-2.5)/2.8
                box(name+" prior attempt engraved tally %02d"%(k+1),P(a0,.121,1.075-(k//6)*.025),D(.004,.005,.023),"Milled graphite",e,.001*s,rot=(0,.15,0))
        cylinder(name+" wrist bearing",P(sig*.344,.014,.927),P(sig*.344,.014,.968),.043*s,"Satin gunmetal",e,v=12)
        box(name+" hand palm",P(sig*.348,.018,.875),D(.08,.09,.075),"Undersuit ▪ carbon weave",hand,.015*s)
        plate(name+" gauntlet back",sig*.348*s*w,.058*s*d,.879*s,.039*s*w,.035*s,.018*s,main,hand,w=.008*s)
        for k in range(3):
            xx=sig*.348+(k-1)*.025; zz=.828-.007*(1-abs(k-1))-(.055 if style=="silence" else 0)
            cylinder(name+" finger first segment",P(xx,.024,.849),P(xx,.034,zz),.0105*s,"Satin gunmetal",hand,v=8,bevelw=.004*s)
            ell(name+" finger joint",P(xx,.034,zz),D(.024,.025,.023),accent,hand,8,6)
            cylinder(name+" finger tip",P(xx,.034,zz),P(xx,.052,zz-.018),.010*s,"Undersuit ▪ carbon weave",hand,v=8)
        cylinder(name+" opposing thumb",P(sig*.307,.023,.885),P(sig*.291,.055,.854),.013*s,accent,hand,v=8)
        # Hip and lower legs with true knee pivots, heel anchored to ground.
        th=jt("Leg."+side,P(sig*.108,0,.86))
        kn=jt("Shin."+side,P(sig*.125,.006,.50),th)
        foot=jt("Foot."+side,P(sig*.133,.00,.125),kn)
        shell(name+" thigh support",[(.51*s,.071*s*w,.075*s*d,sig*.126*s*w,0),(.68*s,.091*s*w,.091*s*d,sig*.117*s*w,0),(.83*s,.095*s*w,.096*s*d,sig*.112*s*w,0)],"Undersuit ▪ carbon weave",th,12,.8)
        plate(name+" cuisse plating",sig*.12*s*w,.076*s*d,.675*s,.086*s*w,.125*s,.073*s,main,th,w=.014*s)
        ell(name+" patella pivot",P(sig*.125,.015,.50),D(.167,.17,.14),"Satin gunmetal",kn,16,8)
        plate(name+" knee guard",sig*.125*s*w,.111*s*d,.507*s,.073*s*w,.060*s,.045*s,accent,kn,w=.009*s)
        shell(name+" tapered shin armor",[(.15*s,.073*s*w,.07*s*d,sig*.133*s*w,-.012*s),(.25*s,.084*s*w,.086*s*d,sig*.13*s*w,-.01*s),(.415*s,.088*s*w,.094*s*d,sig*.125*s*w,-.002*s),(.46*s,.070*s*w,.074*s*d,sig*.125*s*w,0)],main,kn,12,.70,False,.009*s)
        plate(name+" tibial vent armor",sig*.13*s*w,.075*s*d,.302*s,.066*s*w,.115*s,.042*s,accent,kn,w=.009*s)
        for k in range(3):box(name+" tibial vents",P(sig*.13,.098,.273+k*.03),D(.074,.008,.013),"Milled graphite",kn,.002*s)
        # two rear pistons
        for a0 in (-.033,.033):
            cylinder(name+" exposed return piston",P(sig*.13+a0,-.081,.23),P(sig*.125+a0,-.087,.44),.013*s,"Silver machining",kn,v=8,bevelw=.003*s)
        shell(name+" boot shell",[(.035*s,.082*s*w,.136*s*d,sig*.134*s*w,.039*s*d),(.066*s,.086*s*w,.142*s*d,sig*.134*s*w,.042*s*d),(.11*s,.08*s*w,.112*s*d,sig*.133*s*w,.014*s*d),(.16*s,.068*s*w,.072*s*d,sig*.133*s*w,-.013*s*d)],"Milled graphite",foot,12,.60,False,.008*s)
        plate(name+" armoured toe",sig*.134*s*w,.125*s*d,.092*s,.077*s*w,.042*s,.063*s,main,foot,w=.011*s)
        for k in range(4):
            box(name+" segmented boot tread",P(sig*.134,-.057+k*.065,.019),D(.149,.047,.038),accent,foot,.004*s)
    # role-specific signature construction; no generic recolor silhouettes
    if style=='hero':
        # tattered maintenance coat panel with folded facets (mechanical protagonist)
        vs=[];f=[]
        for r in range(5):
            for k in range(5):
                xx=(-.15+k*.075)*s*w;yy=(-.14-.026*r+.018*sin(k*2+r*.48))*s*d;zz=(.87-r*.074-.009*(k%2))*s;vs.append((xx,yy,zz))
        for r in range(4):
            for k in range(4):f.append((r*5+k,r*5+k+1,(r+1)*5+k+1,(r+1)*5+k))
        o=mesh(name+" torn service mantle",vs,f,"Deep maroon",ROOT,True);mo=o.modifiers.new("Cloth edge thickness","SOLIDIFY");mo.thickness=.004*s
    elif style=='rust':
        # hammer-like forge right forearm and left saw-shield, oxided grille
        r=JOINTS["Forearm.R"];l=JOINTS["Forearm.L"]
        for sig,j in ((1,r),(-1,l)):
            shell(name+" massive knuckle armour",[(.82*s,.11*s*w,.11*s*d,sig*.35*s*w,.04*s),(1.0*s,.14*s*w,.14*s*d,sig*.34*s*w,.04*s),(1.13*s,.1*s*w,.10*s*d,sig*.32*s*w,0)],"Burnt oxide",j,12,.55,False,.018*s)
            for k in range(3):
                plate(name+" raised grip ridge",sig*.34*s*w,.19*s*d,(.88+k*.071)*s,.105*s*w,.021*s,.028*s,accent,j,w=.006*s)
        plate(name+" crusher jaw armor",0,.15*s*d,1.12*s,.16*s*w,.071*s,.07*s,accent,waist,w=.012*s)
        for k in range(5):box(name+" ember grate",P((k-2)*.046,.199,1.116),D(.025,.014,.061),eye,waist,.005*s)
    elif style=='silence':
        # elongated outer crescent vanes stand behind the shoulders.
        for sig in (-1,1):
            pts=[(sig*.20*s*w,-.20*s*d,1.18*s),(sig*.37*s*w,-.19*s*d,1.52*s),(sig*.43*s*w,-.13*s*d,1.74*s),(sig*.35*s*w,-.06*s*d,1.9*s)]
            tube(name+" silent tuning vane",pts,.036*s,accent,waist,10)
            tube(name+" tuning edge",[(x,y+.035*s,z) for x,y,z in pts],.010*s,eye,waist,8)
        # layered skirt tails; silhouette like a mourning sentinel
        for k in range(5):
            ang=pi+(.3+k*.6)
            x=cos(ang)*.17*s*w;y=sin(ang)*.13*s*d
            box(name+" resonator skirt", (x,y,.77*s),(.078*s,.09*s,.42*s),"Ink ceramic",ROOT,.018*s,rot=(.17*cos(ang),.17*sin(ang),ang-pi/2))
    elif style in ('zero','captain'):
        # tall dorsal frame, projecting shoulder blades, rank collar
        for sig in (-1,1):
            a=JOINTS["Arm."+("R" if sig>0 else "L")]
            if style=="captain" or sig<0:
                shell(name+" command shoulder wing",[(1.31*s,.08*s*w,.09*s*d,sig*.32*s*w,0),(1.45*s,.15*s*w,.10*s*d,sig*.36*s*w,0),(1.56*s,.04*s*w,.045*s*d,sig*.43*s*w,0)],accent,a,10,.55,False,.013*s)
            else:
                for k in range(3):cylinder(name+" broken shoulder strut",P(sig*.31,-.02+k*.03,1.37),P(sig*(.42-k*.024),-.028+k*.025,1.49-k*.04),.023*s,"Silver machining",a,r2=.004*s,v=7)
            cylinder(name+" rear spinal harp",P(sig*.1,-.28,1.13),P(sig*.175,-.28,1.60 if style=='captain' else 1.55),.038*s,accent,waist,v=10)
            cylinder(name+" spinal harp energy",P(sig*.175,-.28,1.60 if style=='captain' else 1.55),P(sig*.18,-.28,1.64 if style=='captain' else 1.58),.027*s,eye,waist,v=10)
        if style=='captain':
            # royal industrial red-bronze cloak with split center and layered collar, no generic cylinder
            for sig in (-1,1):
                vs=[];f=[]
                for r in range(7):
                    for k in range(5):
                        xx=sig*(.025+k*(.055+r*.006))*s*w;yy=(-.23-r*.027+.018*cos(k*1.8+r*.8))*s*d;zz=(1.42-r*.17-.016*(k%2))*s;vs.append((xx,yy,zz))
                for r in range(6):
                    for k in range(4):f.append((r*5+k,r*5+k+1,(r+1)*5+k+1,(r+1)*5+k))
                o=mesh(name+" split command cloak",vs,f,"Deep maroon",waist,True);mod=o.modifiers.new("Double-faced heavy cloth","SOLIDIFY");mod.thickness=.006*s
        else:
            # twelve missing stars/attempts removed from a shattered plate
            plate(name+" attempt ledger",0,.185*s*d,1.11*s,.118*s*w,.037*s,.028*s,"Burnt oxide",waist,w=.006*s)
            for k in range(12):box(name+" numbered ledger notch",P((k-5.5)*.016,.201,1.11),D(.007,.007,.038),"Satin gunmetal",waist,.002*s)
    elif style=='erased':
        # broken exoskeleton: offset spine, exposed hoses and corrupted antennae
        for sig in (-1,1):
            a=JOINTS["Arm."+("R" if sig>0 else "L")]
            for i in range(2):
                x=sig*(.28+i*.045)*s*w
                cylinder(name+" fractured shoulder strut",(x,-.02*s,1.40*s),(x+sig*.05*s,-.07*s,(1.56+i*.04)*s),.023*s,"Satin gunmetal",a,r2=.004*s,v=7)
        tube(name+" broken root tendril",[P(.13,-.18,1.31),P(.21,-.27,1.26),P(.29,-.26,1.17),P(.34,-.20,1.05)],.014*s,eye,waist)
        cylinder(name+" skewed antenna",P(-.08,.01,1.78),P(-.16,-.03,1.96),.012*s,accent,head,r2=.004*s,v=6)
    # Direction-specific lower-body and surface details.
    if style=="captain":
        for sig in (-1,1):
            # draped tailored coat tail hangs from waist in front-side panels, not rigid cape alone
            vs=[];fs=[]
            for r in range(6):
                for k in range(5):
                    xx=sig*(.015+k*.052+r*.005)*s*w; yy=(.143-.022*k-.012*r+.009*sin(k*2+r*.6))*s*d; zz=(.97-r*.103-.020*(k%2))*s;vs.append((xx,yy,zz))
            for r in range(5):
                for k in range(4):fs.append((r*5+k,r*5+k+1,(r+1)*5+k+1,(r+1)*5+k))
            coat=mesh(name+" officer coat front drape",vs,fs,"Deep maroon",ROOT,True);m=coat.modifiers.new("Heavy cloth thickness","SOLIDIFY");m.thickness=.006*s
            tube(name+" gold officer coat edging",[P(sig*(.015+r*.005),.143-.012*r,.97-r*.103) for r in range(6)],.006*s,"Dull brass edge",ROOT,8)
        plate(name+" command waist insignia",0,.168*s*d,.86*s,.059*s*w,.026*s,.025*s,"Dull brass edge",ROOT,w=.006*s)
    elif style=="rust":
        for sig in (-1,1):
            th=JOINTS["Leg."+("R" if sig>0 else "L")];kn=JOINTS["Shin."+("R" if sig>0 else "L")]
            # heavyweight knee protector and steel gusset
            plate(name+" forge laminated leg guard",sig*.13*s*w,.1*s*d,.32*s,.091*s*w,.118*s,.037*s,"Burnt oxide",kn,w=.014*s)
            for k in range(3):box(name+" old slag ridge",P(sig*.13,.13,.25+k*.071),D(.133,.012,.015),"Oxidized bronze",kn,.004*s)
            tube(name+" black industrial thigh hose",[P(sig*.10,-.075,.81),P(sig*.18,-.095,.70),P(sig*.17,-.07,.56)],.021*s,"Undersuit ▪ carbon weave",th,10)
    else:
        # Carefully placed irregular scars on casings, actual geometry not a noisy color mask.
        for sig in (-1,1):
            kn=JOINTS["Shin."+("R" if sig>0 else "L")]
            if style in ("hero","erased","zero"):
                for k in range(3):
                    x=sig*.13+(k-1)*.022
                    profile(name+" exposed metal abrasion",[(x*s*w,.375*s),((x+.012)*s*w,.366*s),((x+.034)*s*w,.332*s),((x+.024)*s*w,.341*s)],.1*s*d,.102*s*d,"Satin gunmetal",kn,.001*s)

def nora():
    """Nora: adult secondary ship service technician, sober utility kit and raised goggles."""
    name="Nora";waist=jt("Torso",(0,0,.83));head=jt("Head",(0,0,1.421))
    # anatomically tapering cloth silhouette, broad hood and backpack.
    shell(name+" cargo trousers pelvis",[(.69,.12,.084),(.79,.176,.117),(.92,.146,.106)],"Faded olive",ROOT,20,.82)
    shell(name+" fitted quilted coat",[(.87,.151,.11),(.98,.137,.104),(1.13,.17,.11),(1.29,.187,.119),(1.355,.097,.08)],"Nora woven jacket",waist,20,.87)
    for sig in (-1,1):
        # sewn seam and pockets
        tube(name+" raised shoulder seam",[(sig*.17,.03,1.29),(sig*.151,.092,1.25),(sig*.14,.117,1.13)],.006,"Flax fabric",waist,8)
        plate(name+" utility chest pocket",sig*.098,.108,1.155,.066,.061,.026,"Faded olive",waist,w=.009)
        plate(name+" pocket flap",sig*.098,.129,1.19,.069,.026,.021,"Nora woven jacket",waist,w=.006)
        bolt(name+" press stud",sig*.098,.141,1.18,.009,waist,mat="Silver machining")
        plate(name+" coat bottom pocket",sig*.09,.099,.98,.059,.046,.03,"Flax fabric",waist,w=.008)
    tube(name+" coat front zipper",[(0,.122,.90),(0,.125,1.02),(0,.140,1.15),(0,.14,1.30)],.0045,"Dull brass edge",waist,8)
    for k in range(7):
        box(name+" zipper link",(0,.133,1.0+k*.038),(.014,.011,.004),"Milled graphite",waist,.001)
    ell(name+" scarf collar",(0,.005,1.355),(.199,.195,.115),"Nora scarf",waist,24,10)
    torus(name+" rolled scarf hem",(0,.015,1.347),.075,.022,"Deep maroon",waist,axis="Z")
    # asymmetric scarf tail mesh
    vs=[];fs=[]
    for i in range(8):
        for k in range(4):
            vs.append((.04+(.017*i)+(k-1.5)*(.030-.002*i),.132+.013*cos(i*.8+k*.9),1.342-i*.054-.005*(k%2)))
    for i in range(7):
        for k in range(3):fs.append((i*4+k,i*4+k+1,(i+1)*4+k+1,(i+1)*4+k))
    o=mesh(name+" scarf folded tail",vs,fs,"Nora scarf",waist,True);mo=o.modifiers.new("Woven thickness","SOLIDIFY");mo.thickness=.005
    plate(name+" enamel maintenance technician badge",-.10,.145,1.237,.027,.017,.008,"Dull brass edge",waist,w=.003)
    for k in range(2):box(name+" badge blue signal bars",(-.109+k*.018,.151,1.237),(.006,.004,.021),"Blue steel",waist,.001)
    box(name+" radio satchel",(0,-.137,1.13),(.24,.15,.29),"Faded olive",waist,.035)
    for sig in (-1,1):
        tube(name+" backpack shoulder strap",[(sig*.105,-.123,1.28),(sig*.10,.007,1.33),(sig*.105,.102,1.25),(sig*.13,.067,1.07)],.017,"Undersuit ▪ carbon weave",waist,10)
        box(name+" strap adjustment", (sig*.124,.078,1.11),(.049,.026,.07),"Dull brass edge",waist,.007)
    cylinder(name+" radio antenna",(.103,-.18,1.26),(.125,-.20,1.50),.007,"Milled graphite",waist,r2=.003,v=8)
    # Belt, hanging field pouch and asymmetrical fabric creases make silhouette lived-in.
    shell(name+" stitched utility belt",[(.846,.153,.113),(.875,.156,.116),(.898,.15,.112)],"Undersuit ▪ carbon weave",ROOT,20,.7)
    plate(name+" weathered brass belt buckle",0,.116,.874,.031,.023,.023,"Oxidized bronze",ROOT,w=.004)
    box(name+" left hip field bag",(-.158,-.005,.82),(.114,.141,.17),"Nora woven jacket",ROOT,.028,rot=(0,.09,.10))
    plate(name+" field bag folded flap",-.157,.062,.862,.050,.042,.030,"Faded olive",ROOT,w=.009)
    bolt(name+" field bag catch",-.157,.080,.852,.010,ROOT,mat="Dull brass edge")
    for sig in (-1,1):
        for k in range(3):tube(name+" jacket natural side fold",[(sig*.081,.114,.925+k*.055),(sig*.132,.099,.954+k*.055),(sig*.141,.065,.98+k*.052)],.0045,"Nora woven jacket",waist,8)
        for k in range(4):box(name+" utility pocket stitch",(sig*.057,.136,1.127+k*.012),(.007,.004,.003),"Flax fabric",waist,.001)
    ell(name+" neck",(0,0,1.387),(.096,.090,.112),"Nora skin",head,20,12)
    # Anatomical face with cheek width, defined chin, brow plane and chin/neck transition.
    # Stylized larger eyes and softened shape, with the goggles raised above the hairline.
    shell(name+" tapered sculpted face",[(1.422,.039,.047,0,.012),(1.458,.067,.070,0,.020),(1.498,.084,.085,0,.014),(1.534,.091,.089,0,.005),(1.566,.091,.088,0,-.001),(1.601,.080,.078,0,-.007),(1.626,.041,.047,0,-.012)],"Nora skin",head,32,.90,True)
    # Hair sweeps over the back and cheeks, distinct from woven pilot hood.
    shell(name+" swept sculpted hair cap",[(1.475,.080,.056,0,-.057),(1.53,.097,.082,0,-.037),(1.59,.102,.087,0,-.026),(1.628,.083,.073,0,-.018),(1.657,.035,.035,0,-.02)],"Nora hair",head,28,.85,True)
    for sig in (-1,1):
        # recessed ear cup and rounded cartilage
        ell(name+" ear exterior",(sig*.093,-.005,1.53),(.031,.047,.061),"Nora skin",head,20,10)
        ell(name+" ear cartilage fold",(sig*.104,.012,1.53),(.014,.018,.031),"Nora skin",head,16,8)
        ell(name+" curled hair lock",(sig*.087,.023,1.571),(.038,.091,.090),"Nora hair",head,18,10,rot=(.12,sig*.18,.12))
        # Rounded almond forms: larger iris/clear highlight, dark upper lid only.
        ell(name+" eye socket",(sig*.040,.087,1.553),(.039,.016,.021),"Nora hair",head,20,10,rot=(0,0,sig*.06))
        ell(name+" eye bright sclera",(sig*.040,.096,1.553),(.033,.014,.015),"Sclera",head,20,12,rot=(0,0,sig*.06))
        ell(name+" expressive iris",(sig*.038,.102,1.553),(.015,.008,.014),"Iris",head,20,12)
        ell(name+" dark pupil",(sig*.037,.106,1.553),(.007,.005,.009),"Dark glass",head,14,8)
        ell(name+" eye brilliant glint",(sig*.034,.109,1.558),(.005,.004,.005),"Sclera",head,12,8)
        tube(name+" sculpted upper eyelid",[(sig*.019,.094,1.555),(sig*.029,.102,1.561),(sig*.045,.100,1.561),(sig*.059,.091,1.557)],.0028,"Nora hair",head,8)
        tube(name+" soft lower eyelid",[(sig*.019,.093,1.552),(sig*.036,.100,1.547),(sig*.057,.089,1.550)],.0032,"Nora skin",head,8)
        tube(name+" relaxed eyebrow",[(sig*.017,.092,1.577),(sig*.039,.095,1.581),(sig*.061,.078,1.574)],.0035,"Nora hair",head,9)
        for k in range(3):
            # earthy small freckle clusters, no painted noise over the whites
            ell(name+" cheek freckle",(sig*(.052+k*.008),.081-k*.004,1.525+(k%2)*.005),(.0026,.0020,.0023),"Oxidized bronze",head,8,6)
    ell(name+" nose bridge",(0,.099,1.541),(.027,.026,.045),"Nora skin",head,20,12)
    ell(name+" nose soft tip",(0,.110,1.528),(.031,.026,.024),"Nora skin",head,20,10)
    for sig in (-1,1):ell(name+" nostril wing",(sig*.011,.106,1.524),(.016,.016,.012),"Nora skin",head,14,8)
    # Sculpted smile; closed lips remain kind rather than exaggerated teeth.
    tube(name+" upper lip",[(-.025,.088,1.495),(-.012,.097,1.498),(0,.102,1.496),(.012,.097,1.498),(.025,.088,1.495)],.0032,"Deep maroon",head,8)
    tube(name+" lower full lip",[(-.023,.089,1.494),(0,.101,1.491),(.023,.089,1.494)],.0045,"Nora skin",head,9)
    # Distinct soft cowl, raised goggles, asymmetric fringe and little looped braid.
    shell(name+" soft pilot cap",[(1.602,.101,.082,0,-.020),(1.632,.090,.079,0,-.021),(1.658,.065,.062,0,-.021),(1.675,.026,.034,0,-.021)],"Faded olive",head,24,.85)
    # Four offset sculpted locks tapered at their roots and tips, swept diagonally
    # from the scalp across the forehead rather than stacked round primitive bangs.
    for i in range(4):
        x=-.065+i*.018
        ztip=1.579+i*.004
        shell(name+" sculpted side-swept lock",[(ztip,.006,.008,x-.014,.074),(ztip+.018,.014,.016,x-.008,.078),(ztip+.042,.023,.019,x+.013,.066),(1.649,.010,.011,x+.027,.035)],"Nora hair",head,14,.82,True)
    for k in range(5):
        ell(name+" tied back braid knot",(0.070+.009*sin(k),-.065-.010*k,1.495-.026*k),(.034,.040,.039),"Nora hair",head,12,8,rot=(.2,0,.18))
    box(name+" small red hair tie",(.073,-.105,1.388),(.033,.032,.012),"Nora scarf",head,.003)
    # Goggles placed higher than v1 to leave expressive face unobstructed.
    for sig in (-1,1):
        torus(name+" brass raised goggles",(sig*.043,.071,1.638),.022,.006,"Oxidized bronze",head,seg=20)
        cylinder(name+" smoky optics",(sig*.043,.070,1.638),(sig*.043,.078,1.638),.017,"Dark glass",head,v=16,bevelw=.002)
        tube(name+" worn goggle strap",[(sig*.065,.061,1.638),(sig*.091,.023,1.635),(sig*.091,-.035,1.63)],.008,"Undersuit ▪ carbon weave",head,8)
    box(name+" goggle center bridge",(0,.075,1.639),(.038,.017,.010),"Oxidized bronze",head,.004)
    for sig,side in [(-1,"L"),(1,"R")]:
        arm=jt("Arm."+side,(sig*.177,0,1.268),waist);fore=jt("Forearm."+side,(sig*.227,.006,1.065),arm);hand=jt("Hand."+side,(sig*.248,.018,.856),fore)
        shell(name+" coat upper sleeve",[(1.065,.047,.054,sig*.227,.01),(1.158,.052,.054,sig*.205,0),(1.25,.067,.065,sig*.187,0),(1.295,.043,.045,sig*.175,0)],"Nora woven jacket",arm,18,.85)
        ell(name+" fabric elbow",(sig*.228,.006,1.065),(.09,.09,.10),"Nora woven jacket",fore,16,8)
        shell(name+" rolled fore sleeve",[(.895,.036,.043,sig*.245,.017),(.945,.049,.051,sig*.238,.01),(1.045,.049,.052,sig*.228,.006)],"Nora woven jacket",fore,16,.83)
        plate(name+" reinforced elbow patch",sig*.23,.048,1.065,.037,.047,.015,"Flax fabric",fore,w=.008)
        torus(name+" cuff hem",(sig*.246,.014,.894),.037,.009,"Flax fabric",fore,axis='Z',seg=16)
        for k in range(2):
            tube(name+" folded sleeve crease",[(sig*.196,.033,1.005+k*.036),(sig*.231,.052,1.00+k*.036),(sig*.267,.033,1.014+k*.032)],.0045,"Flax fabric",fore,8)
        if side=="L":plate(name+" ship service sleeve insignia",sig*.194,.063,1.226,.023,.015,.012,"Blue steel",arm,w=.003)
        ell(name+" gloved palm",(sig*.248,.018,.83),(.059,.065,.081),"Undersuit ▪ carbon weave",hand,14,8)
        for k in range(4):
            x=sig*.248+(k-1.5)*.014
            cylinder(name+" glove finger",(x,.024,.80),(x,.033,.778-.008*(k%2)),.0068,"Nora skin",hand,v=8,bevelw=.003)
        cylinder(name+" glove thumb",(sig*.215,.019,.84),(sig*.20,.036,.817),.009,"Nora skin",hand,v=9,bevelw=.003)
        # thigh, knee, cuff and foot
        th=jt("Leg."+side,(sig*.092,0,.788));kn=jt("Shin."+side,(sig*.103,.005,.443),th);foot=jt("Foot."+side,(sig*.105,0,.113),kn)
        shell(name+" tailored cargo thigh",[(.44,.054,.063,sig*.10,.003),(.62,.073,.077,sig*.098,0),(.795,.08,.082,sig*.091,0)],"Faded olive",th,18,.88)
        plate(name+" double stitched cargo pouch",sig*.13,.065,.61,.046,.073,.039,"Nora woven jacket",th,w=.012)
        ell(name+" trouser knee",(sig*.103,.008,.44),(.113,.12,.112),"Faded olive",kn,16,9)
        plate(name+" canvas knee pad",sig*.103,.069,.445,.045,.043,.035,"Flax fabric",kn,w=.010)
        shell(name+" trouser calf",[(.12,.041,.046,sig*.107,-.005),(.22,.052,.055,sig*.105,-.004),(.38,.055,.065,sig*.103,0),(.44,.05,.055,sig*.103,0)],"Faded olive",kn,16,.82)
        shell(name+" mechanic boot",[(.028,.062,.108,sig*.107,.038),(.055,.065,.113,sig*.107,.039),(.12,.056,.079,sig*.107,.009),(.18,.048,.050,sig*.107,-.013)],"Milled graphite",foot,16,.66,True)
        plate(name+" worn boot cap",sig*.107,.12,.081,.058,.033,.045,"Oxidized bronze",foot,w=.009)
        for k in range(3):
            yy=.045+k*.021;zz=.132-k*.011
            tube(name+" laced boot cross",[(sig*.107-.025,yy,zz),(sig*.107,yy+.011,zz+.01),(sig*.107+.025,yy,zz)],.0035,"Flax fabric",foot,8)
        tube(name+" trouser front stitch",[(sig*.10,.059,.52),(sig*.10,.076,.65),(sig*.088,.075,.775)],.004,"Flax fabric",th,8)
        for k in range(3): box(name+" boot tread",(sig*.107,-.035+.06*k,.016),(.108,.04,.032),"Undersuit ▪ carbon weave",foot,.004)

    JOINTS["Head"].rotation_euler.y=-.045
    JOINTS["Arm.L"].rotation_euler.x=-.10
    JOINTS["Arm.R"].rotation_euler.x=-.04
    JOINTS["Forearm.L"].rotation_euler.x=-.34
    JOINTS["Forearm.R"].rotation_euler.x=-.14
    JOINTS["Arm.L"].rotation_euler.y=-.07
    JOINTS["Arm.R"].rotation_euler.y=.058
    bpy.context.view_layer.update()

def drone(name,scale,patrol=False):
    s=scale;body=jt("Torso",(0,0,.39*s));head=jt("Head",(0,0,.43*s),body)
    main="Satin gunmetal" if patrol else "Glazed ceramic bone"; accent="Burnt oxide" if patrol else "Oxidized bronze"; eye="Warning filament" if patrol else "Cyan beacon"
    def P(x,y,z):return (x*s,y*s,z*s)
    # floating octagonal service module; patrol is a broader aggressive armored sentry.
    shell(name+" core octagonal chassis",[(.17*s,.10*s,.08*s),(.25*s,.245*s,.19*s),(.48*s,.265*s,.205*s),(.56*s,.20*s,.17*s),(.62*s,.083*s,.085*s)],main,body,16,.58,False,.009*s)
    plate(name+" central armored visor",0,.198*s,.43*s,.192*s,.10*s,.04*s,"Milled graphite",head,w=.013*s)
    torus(name+" circular optic rim",P(0,.231,.432),.073*s,.014*s,accent,head)
    cylinder(name+" optical eye",P(0,.229,.432),P(0,.246,.432),.055*s,eye,head,v=20,bevelw=.006*s)
    for sig in (-1,1):
        q=jt("Arm."+("L" if sig<0 else "R"),P(sig*.21,0,.40),body)
        cylinder(name+" articulated outrigger",P(sig*.18,0,.40),P(sig*.36,0,.40),.042*s,"Satin gunmetal",q,v=12)
        shell(name+" outrigger lift pod",[(.16*s,.082*s,.105*s,sig*.36*s,-.01*s),(.22*s,.11*s,.12*s,sig*.36*s,-.01*s),(.44*s,.125*s,.135*s,sig*.36*s,-.01*s),(.54*s,.07*s,.091*s,sig*.36*s,-.01*s)],accent,q,12,.65,False,.007*s)
        torus(name+" lift throat",P(sig*.36,-.01,.175),.075*s,.016*s,"Milled graphite",q,axis="Z")
        cylinder(name+" lift interior",P(sig*.36,-.01,.157),P(sig*.36,-.01,.17),.055*s,eye,q,v=16,bevelw=.003)
        plate(name+" lift status panel",sig*.36*s,.12*s,.40*s,.065*s,.042*s,.02*s,main,q,w=.006*s)
        for zz in (.34,.38,.42):box(name+" heat slot",P(sig*.36,.134,zz),(.075*s,.009*s,.015*s),"Milled graphite",q,.003*s)
        if patrol:
            # fictional stabilizer vanes and visual telegraph rails, not weapon-specific
            plate(name+" swept outer vane",sig*.49*s,-.012*s,.42*s,.115*s,.06*s,.20*s,main,q,w=.009*s)
            tube(name+" red telegraph edge",[P(sig*.43,.11,.48),P(sig*.57,.11,.45),P(sig*.59,.08,.39)],.012*s,eye,q,8)
        else:
            cylinder(name+" articulated service claw",P(sig*.22,.07,.31),P(sig*.28,.16,.11),.018*s,accent,q,v=9)
            for k in (-1,1):cylinder(name+" manipulator tip",P(sig*.28,.16,.11),P(sig*.28+k*.025,.21,.073),.010*s,"Satin gunmetal",q,v=8)
    # central underside thruster, antennas; floating height handled in gameplay.
    cylinder(name+" lower power collar",P(0,0,.035),P(0,0,.18),.085*s,"Milled graphite",body,r2=.11*s,v=12)
    cylinder(name+" central lift emitter",P(0,0,.007),P(0,0,.035),.055*s,eye,body,v=12)
    for sig in (-1,1):
        cylinder(name+" twin receiver",P(sig*.12,-.04,.55),P(sig*.21,-.08,.69),.017*s,accent,body,r2=.004*s,v=8)
        ell(name+" antenna bead",P(sig*.21,-.08,.695),(.034*s,.034*s,.034*s),eye,body,12,8)
    if not patrol:
        badge(name+" hand-painted star",(0,.224,.32),.034*s,"Dull brass edge",body)
    else:
        plate(name+" tracking crown",0,.10*s,.61*s,.12*s,.06*s,.11*s,accent,body,w=.009*s)

def beast():
    name="Rail Maw"; body=jt("Torso",(0,-.03,.83));head=jt("Head",(0,.61,.91),body)
    # four-legged machine with low-slung humped spine, dramatic jaw and angular spine.
    shell(name+" central ribcage",[(.46,.245,.49,0,-.05),(.61,.35,.61,0,-.08),(.87,.37,.58,0,-.10),(1.04,.25,.42,0,-.14),(1.13,.115,.20,0,-.19)],"Milled graphite",body,20,.73,False,.012)
    shell(name+" segmented dorsal cuirass",[(.76,.33,.54,0,-.13),(.94,.34,.48,0,-.18),(1.09,.23,.43,0,-.22),(1.16,.115,.30,0,-.23)],"Burnt oxide",body,18,.64,False,.016)
    for k in range(5):
        y=-.62+k*.205
        box(name+" armored spine segment",(0,y,1.11),(.21,.17,.145),"Oxidized bronze",body,.024,rot=(.12*(k-2),0,0))
        for sig in (-1,1):
            tube(name+" exposed rib cage",[(sig*.105,y,1.12),(sig*.27,y,1.0),(sig*.37,y,.81),(sig*.29,y,.61)],.027,"Satin gunmetal",body,10)
    # planate neck and skull, forward +Y
    tube(name+" articulated neck collar",[(0,.32,.91),(0,.48,.96),(0,.62,.94)],.179,"Undersuit ▪ carbon weave",head,16)
    shell(name+" elongated blade skull",[(.735,.105,.24,0,.73),(.83,.18,.30,0,.76),(.97,.19,.30,0,.70),(1.08,.131,.21,0,.66),(1.14,.056,.10,0,.63)],"Burnt oxide",head,16,.58,False,.011)
    plate(name+" snout prow",0,.985,.889,.15,.082,.10,"Milled graphite",head,w=.018)
    for sig in (-1,1):
        x=sig*.10
        plate(name+" blade optic",x,.98,.974,.047,.018,.025,"Warning filament",head,shape=[(-1,-.7),(.72,-1),(1,.4),(-.72,.95)],w=.004)
        cylinder(name+" sawed ear spike",(sig*.145,.63,1.035),(sig*.27,.44,1.29),.06,"Oxidized bronze",head,r2=.004,v=7,bevelw=.007)
    # movable mechanical lower jaw with three pairs of readable blunt teeth
    jaw=jt("Jaw",(0,.65,.79),head)
    shell(name+" lower mandible",[(.68,.105,.19,0,.79),(.73,.139,.22,0,.82),(.775,.123,.19,0,.83)],"Satin gunmetal",jaw,12,.58,False,.011)
    for sig in (-1,1):
        for k in range(3):
            y=.85+k*.052
            cylinder(name+" ceramic lower fang",(sig*.11,y,.768),(sig*.11,y,.805+.008*k),.013,"Glazed ceramic bone",jaw,r2=.004,v=6)
            cylinder(name+" upper fang",(sig*.115,y,.849),(sig*.115,y,.807-.004*k),.015,"Glazed ceramic bone",head,r2=.004,v=6)
    # two front legs and two back legs with reversed angular knees, wide stance.
    for fore,y in [('Arm',.34),('Leg',-.42)]:
        for sig,side in [(-1,"L"),(1,"R")]:
            leg=jt(fore+"."+side,(sig*.27,y,.82),body)
            knee=jt(("Forearm" if fore=="Arm" else "Shin")+"."+side,(sig*.40,y-.10,.43),leg)
            foot=jt(("Hand" if fore=="Arm" else "Foot")+"."+side,(sig*.45,y+.12,.12),knee)
            ell(name+" load swivel",(sig*.27,y,.78),(.26,.29,.28),"Satin gunmetal",leg,16,10)
            cylinder(name+" load bearing strut",(sig*.27,y,.76),(sig*.40,y-.10,.43),.076,"Milled graphite",leg,r2=.064,v=12,bevelw=.013)
            ell(name+" upper protective guard",(sig*.34,y-.02,.66),(.22,.26,.28),"Oxidized bronze",leg,14,8,rot=(.2,0,sig*.21))
            cylinder(name+" reversed knee axle",(sig*.33,y-.10,.43),(sig*.47,y-.10,.43),.068,"Satin gunmetal",knee,v=12)
            cylinder(name+" exposed lower actuator",(sig*.40,y-.10,.43),(sig*.45,y+.10,.15),.052,"Milled graphite",knee,r2=.047,v=12)
            cylinder(name+" chrome return piston",(sig*.44,y-.04,.39),(sig*.50,y+.08,.16),.024,"Silver machining",knee,v=10)
            box(name+" crusher ankle",(sig*.45,y+.12,.14),(.15,.17,.11),"Burnt oxide",foot,.026)
            box(name+" claw palm",(sig*.45,y+.17,.076),(.21,.25,.12),"Milled graphite",foot,.023)
            for k in range(3):
                x=sig*.45+(k-1)*.07
                plate(name+" blunt gripping claw",x,y+.29,.073,.03,.044,.09,"Satin gunmetal",foot,w=.008)
    tail=jt("Tail",(0,-.7,.83),body)
    tube(name+" segmented power cable",[(0,-.59,.77),(.03,-.77,.84),(.08,-.94,.9),(.06,-1.07,.78),(0,-1.10,.68)],.052,"Undersuit ▪ carbon weave",tail,12)
    for k in range(4):
        ell(name+" tail link",(.06*sin(k),-.73-.09*k,.86+.05*sin(k*1.8)),(.095,.10,.11),"Oxidized bronze",tail,12,8)
    ell(name+" tail terminal",(.03,-1.09,.73),(.13,.15,.16),"Warning filament",tail,12,9)
def hooks(typ):
    """Rigid joint clips. No root-motion translation; simulation owns world movement/collision."""
    duration={"Idle":60,"Walk":30,"Attack":30,"Stagger":22,"Death":42}
    for key,o in JOINTS.items():
        # Source rest pose in actual local transforms. All joints are parented.
        base_r=o.rotation_euler[:];base_l=o.location[:]
        for clip,count in duration.items():
            ad=o.animation_data_create()
            ac=bpy.data.actions.new(clip+" · "+key);ad.action=ac
            factors={"Idle":(.02,.01),"Walk":(.36 if typ!="beast" else .26,.27),"Attack":(.12,.6),"Stagger":(.15,.11),"Death":(.38,.18)}
            # Every exported clip records all rotation and position channels at neutral boundary.
            for i,t in enumerate([0,.25,.5,.75,1]):
                frame=1+round((count-1)*t)
                r=[0.,0.,0.];l=[0.,0.,0.]
                side=1 if key.endswith(".R") else -1 if key.endswith(".L") else 0
                is_arm=key.startswith(("Arm.","Forearm.","Hand."))
                is_leg=key.startswith(("Leg.","Shin.","Foot."))
                is_upper=key.startswith(("Arm.","Leg."))
                if clip=="Idle":
                    if key=="Torso":r=[.013*sin(t*2*pi),0,.012*sin(t*2*pi)]
                    elif key=="Head":r=[-.02*sin(t*2*pi),.008*sin(t*2*pi),.025*sin(t*2*pi)]
                    elif is_arm:r=[.025*side*sin(t*2*pi),0,0]
                    if typ in ("drone","patrol") and key=="Torso":l[2]=.018*sin(t*2*pi)
                    if typ=="beast" and key=="Tail":r[2]=.08*sin(t*2*pi)
                elif clip=="Walk":
                    wave=sin(2*pi*t)
                    if is_upper:
                        ph=(side if is_leg else -side)
                        r[0]=(.28 if typ=="beast" else .37)*ph*wave
                    elif key.startswith(("Shin.","Forearm.")):r[0]=.23*max(0.,side*wave)
                    elif key=="Torso":r=[.015*cos(t*4*pi),0,.035*wave]
                    elif key=="Head":r[0]=.024*sin(t*4*pi)
                    if typ in ("drone","patrol"):
                        if key=="Torso":r[0]=.08*sin(t*pi);l[2]=.024*sin(t*2*pi)
                        if key.startswith("Arm."):r[1]=side*.09*sin(t*pi)
                elif clip=="Attack":
                    wave=math.sin(pi*t)**1.25
                    if key=="Torso":r=[.06*wave,0,.18*wave]
                    if key=="Head":r[0]=.045*wave
                    if key=="Arm.R":r[0]=-.72*wave if typ not in ("drone","patrol") else -.10*wave;r[1]=.13*wave
                    if key=="Forearm.R":r[0]=-.44*wave
                    if key=="Arm.L":r[0]=.20*wave
                    if key=="Jaw":r[0]=.36*wave
                elif clip=="Stagger":
                    wave=sin(pi*t)
                    if key=="Torso":r[0]=-.17*wave;r[2]=.11*wave
                    if key=="Head":r[0]=.08*wave
                    if is_arm:r[1]=.13*side*wave
                else:
                    # Nonterminal model slump only. Physics/game chooses visibility/downed state.
                    q=t*t
                    if key=="Torso":r[0]=.20*q
                    if key=="Head":r[0]=.26*q
                    if key.startswith("Arm."):r[0]=.11*q;r[1]=side*.1*q
                    if key=="Leg.L" or key=="Leg.R":r[0]=-.13*q
                    if key.startswith("Shin."):r[0]=.22*q
                # Character-specific acting. Keep full-body physics external.
                if typ=="rust":
                    if clip=="Walk":
                        if is_upper:r[0]*=.72
                        if key=="Torso":r[0]+=.035*sin(2*pi*t)
                    elif clip=="Attack":
                        heavy=math.sin(pi*t)**2
                        if key=="Arm.R":r=[-1.11*heavy,.12*heavy,-.16*heavy]
                        if key=="Arm.L":r=[-.82*heavy,-.12*heavy,.16*heavy]
                        if key.startswith("Forearm."):r[0]=-.62*heavy
                        if key=="Torso":r[0]=.20*heavy
                elif typ=="silence":
                    if clip=="Idle":
                        if key=="Head":r[1]=.09*sin(t*2*pi);r[2]=.07*cos(t*2*pi)-.07
                        if key.startswith("Arm."):r[1]=side*.045*sin(t*2*pi)
                    elif clip=="Walk":
                        if is_upper:r[0]*=.70
                        if key=="Torso":r[0]=-.035*sin(pi*t)
                    elif clip=="Attack":
                        reach=math.sin(pi*t)**.75
                        if key.startswith("Arm."):r=[-.78*reach,side*.39*reach,side*.11*reach]
                        if key.startswith("Forearm."):r[0]=-.21*reach
                        if key=="Head":r[0]=-.21*reach
                elif typ in ("zero","erased"):
                    if clip=="Idle":
                        if key=="Head":r[0]=-.03*sin(t*4*pi);r[2]=.045*sin(t*6*pi)
                        if key=="Arm.R":r[0]=.045*sin(t*4*pi)
                    elif clip=="Walk":
                        if key in ("Arm.R","Leg.L"):r[0]*=.71
                        if key=="Torso":r[2]+=.035*sin(t*4*pi)
                    elif clip=="Attack":
                        flick=sin(pi*t)*(1. if typ=="zero" else .75)
                        if key=="Arm.R":r=[-.95*flick,.24*flick,-.19*flick]
                        if key=="Arm.L":r=[-.27*flick,-.11*flick,.10*flick]
                        if key=="Torso":r[2]=.27*flick
                elif typ=="captain":
                    if clip=="Walk":
                        if is_arm:r[0]*=.62
                        if key=="Torso":r[0]*=.40
                    elif clip=="Attack":
                        sweep=math.sin(pi*t)
                        if key=="Arm.R":r=[-.61*sweep,.35*sweep,-.60*sweep]
                        if key=="Forearm.R":r[0]=-.45*sweep
                        if key=="Arm.L":r=[-.12*sweep,-.21*sweep,.10*sweep]
                        if key=="Torso":r[2]=.30*sweep
                elif typ=="tidewarden":
                    wave=sin(2*pi*t);open_wave=sin(pi*t)**1.4
                    if clip=="Walk":
                        if key.startswith(("Leg.","Shin.")):
                            phase=side*(-1 if ".1." in key else 1)
                            r[0]=.27*phase*wave if key.startswith("Leg.") else .18*max(0,phase*wave)
                            r[1]=side*.08*phase*wave
                        if key=="Torso":l[2]=.035*cos(4*pi*t);r[2]=.018*wave
                    elif clip=="Attack":
                        if key.startswith("Arm."):r=[-.24*open_wave,side*.42*open_wave,side*.22*open_wave]
                        if key.startswith("Forearm."):r[0]=-.36*open_wave
                        if key=="Torso":r[0]=.14*open_wave
                    elif clip=="Death":
                        if key=="Torso":l[2]=-.26*t*t
                        if key.startswith("Leg."):r[1]=side*.32*t*t
                elif typ=="witness":
                    wave=sin(2*pi*t);open_wave=sin(pi*t)**1.5
                    if clip=="Idle":
                        if key=="Torso":l[2]=.045*wave
                        if key.startswith("Arm."):r[1]=side*.04*wave
                        if key.startswith("Leg."):r[0]=.04*wave
                    elif clip=="Walk":
                        if key=="Torso":r=[.08*sin(pi*t),0,.025*wave];l[2]=.035*wave
                        if key.startswith("Leg."):r=[.12*sin(pi*t),side*.045*wave,0]
                        if is_arm:r=[.07*wave,side*.08*wave,0]
                    elif clip=="Attack":
                        if key.startswith("Arm."):r=[-.60*open_wave,side*.48*open_wave,side*.12*open_wave]
                        if key.startswith("Forearm."):r[0]=-.25*open_wave
                        if key.startswith("Leg."):r[1]=side*.18*open_wave
                        if key=="Torso":r[0]=-.1*open_wave;l[2]=.12*open_wave
                    elif clip=="Death" and key=="Torso":l[2]=-.34*t*t
                elif typ=="cartographer":
                    wave=sin(2*pi*t);unfold=sin(pi*t)**1.35
                    legphase=0 if key.endswith(".R") else 2*pi/3 if key.endswith(".L") else 4*pi/3
                    if clip=="Idle":
                        if key=="Head":r=[.018*wave,.065*wave,.035*sin(4*pi*t)]
                        if is_arm:r=[.018*wave,side*.025*wave,0]
                    elif clip=="Walk":
                        if is_leg:
                            stride=sin(2*pi*t+legphase)-sin(legphase)
                            r[0]=.16*stride if key.startswith("Leg.") else .12*max(0,stride)
                            if key.startswith("Foot."):r[0]=-.08*stride
                        if key=="Torso":r=[.035*sin(2*pi*t),0,.025*wave]
                        if key=="Head":r=[-.035*wave,0,-.025*wave]
                        if is_arm:r=[.065*wave,side*.06*wave,0]
                    elif clip=="Attack":
                        if key=="Head":r=[-.12*unfold,.13*unfold,.12*unfold]
                        if key.startswith("Arm."):r=[-.12*unfold,side*.48*unfold,side*.20*unfold]
                        if key.startswith("Forearm."):r=[-.22*unfold,side*.30*unfold,0]
                        if key=="Torso":r=[.05*unfold,0,0];l[2]=.06*unfold
                    elif clip=="Death":
                        q=t*t
                        if key=="Torso":l[2]=-.30*q;r[0]=.16*q
                        if is_leg:r[0]=.18*q
                        if key.startswith("Arm."):r=[.15*q,side*.24*q,0]
                elif typ=="gyrekeeper":
                    wave=sin(2*pi*t);load=sin(pi*t)**1.3
                    if clip=="Idle":
                        if key=="Torso":l[2]=.025*wave;r[0]=.018*wave
                        if key.startswith("Forearm."):r[0]=-.05*wave
                    elif clip=="Walk":
                        if key.startswith("Leg."):r[0]=side*.27*wave
                        if key.startswith("Shin."):r[0]=.16*max(0,side*wave)
                        if key.startswith("Arm."):r[0]=-side*.17*wave
                        if key=="Torso":l[2]=.04*cos(4*pi*t);r[2]=.012*wave
                    elif clip=="Attack":
                        if key.startswith("Arm."):r=[-.56*load,side*.25*load,side*.18*load]
                        if key.startswith("Forearm."):r[0]=-.39*load
                        if key=="Torso":r[0]=.21*load;l[2]=-.06*load
                    elif clip=="Death":
                        if key=="Torso":l[2]=-.38*t*t;r[0]=.24*t*t
                        if key.startswith("Arm."):r=[.23*t*t,side*.26*t*t,0]
                        if is_leg:r[0]=.20*t*t
                elif typ=="palimpsest":
                    wave=sin(2*pi*t);hinge=sin(pi*t)**1.2
                    if clip=="Idle":
                        if key=="Head":r=[.03*wave,0,.07*wave]
                        if key.startswith("Forearm."):r[2]=side*.05*wave
                    elif clip=="Walk":
                        if key.startswith("Leg."):r[0]=side*.30*wave
                        if key.startswith("Shin."):r[0]=.23*max(0,side*wave)
                        if key.startswith("Foot."):r[0]=-.12*side*wave
                        if key.startswith("Arm."):r[1]=side*.12*wave;r[0]=-side*.18*wave
                        if key=="Torso":l[2]=.025*cos(4*pi*t);r[1]=.035*wave
                    elif clip=="Attack":
                        if key.startswith("Arm."):r=[-.18*hinge,side*.62*hinge,side*.22*hinge]
                        if key.startswith("Forearm."):r=[-.48*hinge,side*.24*hinge,-side*.32*hinge]
                        if key=="Head":r=[.18*hinge,0,-.12*hinge]
                        if key=="Torso":r[1]=.15*hinge;r[0]=-.10*hinge
                    elif clip=="Death":
                        q=t*t
                        if key=="Torso":l[2]=-.38*q;r[0]=.34*q
                        if key.startswith("Arm."):r=[.25*q,side*.40*q,0]
                        if is_leg:r[0]=.23*q
                elif typ=="orisonwarden":
                    wave=sin(2*pi*t);listen=sin(pi*t)**1.2
                    if clip=="Idle":
                        if key=="Head":r[1]=.065*wave;r[2]=.04*wave
                        if key.startswith("Forearm."):r[2]=side*.025*wave
                    elif clip=="Walk":
                        if key.startswith("Leg."):r[0]=side*.23*wave
                        if key.startswith("Shin."):r[0]=.22*max(0,side*wave)
                        if key.startswith("Foot."):r[0]=-.11*side*wave
                        if key.startswith("Arm."):r[1]=side*.06*wave;r[0]=-side*.14*wave
                        if key=="Torso":l[2]=.031*cos(4*pi*t);r[1]=.025*wave
                    elif clip=="Attack":
                        if key.startswith("Arm."):r[1]=side*.52*listen;r[0]=-.30*listen
                        if key.startswith("Forearm."):r[0]=-.65*listen;r[2]=side*.35*listen
                        if key=="Head":r[0]=-.20*listen;r[1]=.10*listen
                        if key=="Torso":l[2]=.05*listen;r[0]=-.09*listen
                    elif clip=="Death":
                        q=t*t
                        if key=="Torso":l[2]=-.48*q;r[0]=.30*q
                        if key.startswith("Arm."):r[0]=.27*q;r[1]=side*.28*q
                        if is_leg:r[0]=.22*q
                elif typ=="human":
                    if clip=="Idle":
                        if key=="Head":r[0]=.025*sin(t*2*pi);r[1]=.05*sin(t*2*pi)
                        if key=="Torso":r[2]=.016*sin(t*2*pi)
                    elif clip=="Walk":
                        if is_arm:r[0]*=.57
                        if key.startswith("Forearm."):r[0]*=.45
                    elif clip=="Attack":
                        # Nora's generic animation slot is a radio reach/point, not a combat attack.
                        reach=sin(pi*t)
                        if key=="Arm.L":r[0]=-.48*reach
                        if key=="Forearm.L":r[0]=-.55*reach
                        if key=="Torso":r[2]=-.06*reach
                o.rotation_euler=[base_r[j]+r[j] for j in range(3)];o.location=[base_l[j]+l[j] for j in range(3)]
                o.keyframe_insert("rotation_euler",frame=frame);o.keyframe_insert("location",frame=frame)
            ad.action=None;track=ad.nla_tracks.new();track.name=clip;strip=track.strips.new(clip,1,ac);strip.name=clip;strip.extrapolation='NOTHING'
            # only one NLA track per object evaluated by Blender at any given time via glTF export
            o.rotation_euler=base_r;o.location=base_l
    # glTF exporter uses NLA tracks by shared names across objects, producing named clips.
    SC.render.fps=30

def consolidate():
    """Render optimization: one mesh per moving joint, with a shared material palette.
    COLOR_0 contains original individually authored material tints and subtle surface variation.
    Rigid joints remain independent; only static pieces sharing each pivot are combined.
    """
    if "Factory paint" not in M:
        paint("Factory paint","F1F1F1",.24,.49,grain=True)
        paint("Factory metal","F1F1F1",.70,.44,grain=True)
        paint("Factory textile","F5F5F5",.02,.81,grain=True)
        paint("Factory soft surface","F5F5F5",.04,.66)
    src=[o for o in CUR.objects if o.type=="MESH"]
    DG=bpy.context.evaluated_depsgraph_get()
    by_parent={}
    for o in src:
        old=o.data; mat=old.materials[0];nd=mat.node_tree.nodes.get("Principled BSDF")
        base=tuple(mat.diffuse_color);metal=nd.inputs["Metallic"].default_value;rough=nd.inputs["Roughness"].default_value;em=nd.inputs["Emission Strength"].default_value
        new=bpy.data.meshes.new_from_object(o.evaluated_get(DG),preserve_all_data_layers=True,depsgraph=DG)
        o.modifiers.clear();o.data=new
        preserve=bool(em>0 or mat.name=="Dark glass")
        target=mat if preserve else M["Factory metal" if metal>.47 else "Factory textile" if rough>.74 else "Factory soft surface" if mat.name in ("Nora skin","Sclera","Iris") else "Factory paint"]
        new.materials.clear();new.materials.append(target)
        for poly in new.polygons: poly.material_index=0
        ca=new.color_attributes.new(name="Tint",type="BYTE_COLOR",domain="CORNER")
        new.color_attributes.active_color=ca
        for poly in new.polygons:
            for li in poly.loop_indices:
                vec=new.vertices[new.loops[li].vertex_index].co
                if preserve:color=(1.,1.,1.,1.)
                else:
                    # Procedural wear variation independent of asset packaging; retain silhouette,
                    # mute swatches only slightly for believable, used surfaces.
                    # Vertex color API expects linear color; glTF exporter encodes linear.
                    n=.96+.032*sin(vec.x*22.4+vec.z*17.2)+.022*cos(vec.y*31.7-vec.z*8.4)
                    color=tuple(max(0,min(1,b*n)) for b in base[:3])+(1.,)
                ca.data[li].color=color
        by_parent.setdefault(o.parent,[]).append(o)
    for parent,group in by_parent.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in group:o.select_set(True)
        focus=group[0];bpy.context.view_layer.objects.active=focus
        if len(group)>1:bpy.ops.object.join()
        bpy.context.object.name=(parent.name if parent else "Static")+" · authored shell"
        # Join preserves common active color attribute and shared material slots.
        ca=bpy.context.object.data.color_attributes.get("Tint")
        if ca:bpy.context.object.data.color_attributes.active_color=ca

def export_current(name,typ):
    import bmesh
    # Repair all closed authored polygon normals and keep mesh names meaningful.
    for o in CUR.objects:
        if o.type!="MESH":continue
        b=bmesh.new();b.from_mesh(o.data);bmesh.ops.recalc_face_normals(b,faces=list(b.faces));b.to_mesh(o.data);b.free()
    consolidate()
    joint_rest={k:((float(o.location.x),float(o.location.z),-float(o.location.y)), (float(o.rotation_euler.to_quaternion().x),float(o.rotation_euler.to_quaternion().z),-float(o.rotation_euler.to_quaternion().y),float(o.rotation_euler.to_quaternion().w))) for k,o in JOINTS.items()}
    hooks(typ)
    SC.frame_set(1)
    bpy.ops.object.select_all(action='DESELECT')
    for o in CUR.objects:o.select_set(True)
    bpy.context.view_layer.objects.active=ROOT
    opts=dict(filepath=str(OUT/(name+".glb")),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_frame_range=False,export_force_sampling=True,export_image_format='AUTO',export_texcoords=True,export_normals=True,export_tangents=False,export_materials='EXPORT',export_extras=True,export_vertex_color='ACTIVE')
    bpy.ops.export_scene.gltf(**opts)
    # Blender 4.3 NLA-track glTF export omits static translation on animated empty
    # nodes when it optimizes away constant translation channels. A missing
    # translation means zero in the glTF spec, which collapses these joints.
    # Preserve the actual authored rest pivots as node TRS (no geometry change).
    import struct
    path=OUT/(name+".glb");b=path.read_bytes();jl=struct.unpack_from("<I",b,12)[0]
    data=json.loads(b[20:20+jl]);patched=0
    for node in data["nodes"]:
        if node.get("name") in joint_rest:
            node["translation"],node["rotation"]=joint_rest[node["name"]];patched+=1
    assert patched==len(joint_rest),(name,patched,len(joint_rest))
    j=json.dumps(data,ensure_ascii=False,separators=(",",":")).encode("utf-8")
    j+=b" "*((-len(j))%4);bin_chunks=b[20+jl:]
    path.write_bytes(struct.pack("<4sII",b"glTF",2,20+len(j)+len(bin_chunks))+struct.pack("<I4s",len(j),b"JSON")+j+bin_chunks)
    # Raw authored tri budget at final mesh modifiers, glTF JSON will also be validated independently.
    DG=bpy.context.evaluated_depsgraph_get();tris=0
    for o in CUR.objects:
        if o.type=="MESH":
            data=o.evaluated_get(DG).to_mesh();data.calc_loop_triangles();tris+=len(data.loop_triangles);o.evaluated_get(DG).to_mesh_clear()
    print(f"ACTOR_READY {name}.glb triangles={tris} joints={len(JOINTS)} bytes={(OUT/(name+'.glb')).stat().st_size}",flush=True)
    # Unlink authored object collection and clear memory between exports; geometry retained in GLB.
    for o in list(CUR.objects):bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.collections.remove(CUR)
    for ms in list(bpy.data.meshes):
        if ms.users==0:bpy.data.meshes.remove(ms)
    for ac in list(bpy.data.actions):
        if ac.users==0:bpy.data.actions.remove(ac)
    return tris

SPECS=[
("hero",dict(name="Saqr • Attempt 12",s=1.,w=1.,main="Glazed ceramic bone",accent="Oxidized bronze",eye="Amber spark",style="hero")),
("nora",None),
("zez",None),
("patrol",None),
("erased",dict(name="Erased • Broken duplicate",s=1.06,w=.84,d=.91,main="Ink ceramic",accent="Burnt oxide",eye="Void violet",style="erased",arms=.85,head=.93)),
("beast",None),
("rust",dict(name="The Rust Lock",s=1.53,w=1.11,d=1.07,main="Burnt oxide",accent="Oxidized bronze",eye="Warning filament",style="rust",arms=1.17)),
("silence",dict(name="The Silent Lock",s=1.31,w=.91,d=.93,main="Ink ceramic",accent="Glacier pale enamel",eye="Frost monofilament",style="silence",arms=.85,head=.87)),
("zero",dict(name="Attempt Zero",s=1.66,w=1.1,d=1.10,main="Satin gunmetal",accent="Burnt oxide",eye="Void violet",style="zero",arms=1.2)),
("captain",dict(name="The Captain",s=1.71,w=1.08,d=1.1,main="Milled graphite",accent="Dull brass edge",eye="Cyan beacon",style="captain",arms=1.14))
]
filter_names=os.environ.get("SCRAP_ACTORS","").strip().split(",")
for name,spec in SPECS:
    if filter_names!=[""] and name not in filter_names:continue
    start(name)
    typ="robot"
    if name=="nora":nora();typ="human"
    elif name=="zez":drone("Zez • Companion",1.0);typ="drone"
    elif name=="patrol":drone("Patrol • Hull sentry",1.52,True);typ="patrol"
    elif name=="beast":beast();typ="beast"
    else:robot_body(spec);typ=spec.get("style","hero")
    export_current(name,typ)

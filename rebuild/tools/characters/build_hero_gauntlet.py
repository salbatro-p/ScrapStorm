"""Original articulated Saqr FPP hero gauntlet from the V2 visual language.
Blender axes: rear end at y=0, hand points toward +Y. glTF/Godot: rear z=0,
front toward -Z, Y up. No avatar or collision data included.
"""
import os, importlib.util, math, json
from pathlib import Path
import bpy
from mathutils import Vector
HERE=Path(__file__).resolve().parent
OUT=Path(os.environ.get("SCRAP_GAUNTLET_OUT",HERE.parents[1]/"game/assets/characters"))
OUT.mkdir(parents=True,exist_ok=True)
old_act=os.environ.get("SCRAP_ACTORS");old_out=os.environ.get("SCRAP_CHARACTER_OUT")
os.environ["SCRAP_ACTORS"]="__GAUNTLET_SOURCE_ONLY__";os.environ["SCRAP_CHARACTER_OUT"]=str(OUT)
spec=importlib.util.spec_from_file_location("scrap_v2_author",HERE/"build_characters.py")
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
if old_act is None:os.environ.pop("SCRAP_ACTORS",None)
else:os.environ["SCRAP_ACTORS"]=old_act
if old_out is None:os.environ.pop("SCRAP_CHARACTER_OUT",None)
else:os.environ["SCRAP_CHARACTER_OUT"]=old_out
# Pressure-suit palette (same physical material classes as original).
for _name,_rgb in {
    "Undersuit ▪ carbon weave":"89969A",
    "Satin gunmetal":"71848C",
    "Milled graphite":"4A5A62",
    "Glazed ceramic bone":"D3C9AD",
    "Oxidized bronze":"967957",
    "Dull brass edge":"B29B66",
}.items():
    A.M[_name].diffuse_color=A.rgb(_rgb)
A.paint("Saqr camera teal ceramic","6B9698",.26,.51,grain=True)
A.paint("Saqr camera teal titanium","6B9698",.65,.47,grain=True)
# Original authored palette remains shared with Saqr body.
M=A.M;box=A.box;ell=A.ell;cyl=A.cylinder;tube=A.tube;tor=A.torus;mesh=A.mesh
A.start("hero_gauntlet")
ROOT=A.ROOT
wrist=A.jt("Wrist",(0,.408,-.006))
palm=A.jt("Palm",(0,.452,-.010),wrist)

def long_shell(name,rings,mat,j=None,sides=20,power=.70,bevel=.005,smooth=True):
    vs=[];fs=[]
    for y,rx,rz,cx,cz in rings:
        for i in range(sides):
            a=2*math.pi*i/sides;co,si=math.cos(a),math.sin(a)
            vs.append((cx+rx*math.copysign(abs(co)**power,co),y,cz+rz*math.copysign(abs(si)**power,si)))
    fs.append(tuple(reversed(range(sides))))
    for i in range(len(rings)-1):
        for k in range(sides):fs.append((i*sides+k,i*sides+(k+1)%sides,(i+1)*sides+(k+1)%sides,(i+1)*sides+k))
    fs.append(tuple((len(rings)-1)*sides+k for k in range(sides)))
    return mesh(name,vs,fs,mat,j,smooth,bevel)

def dorsal_plate(name,outline,mat,j=None,thick=.018,bevel=.004):
    # actual solid angled plate, 3-D points follow the arm surface and proper outer edges
    N=len(outline);vs=[(x,y,z-thick) for x,y,z in outline]+list(outline)
    fs=[tuple(reversed(range(N))),tuple(range(N,2*N))]
    fs.extend((i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N))
    return mesh(name,vs,fs,mat,j,False,bevel)

def sector(name,rings,theta0,theta1,mat,j=None,thick=.012,segments=8,bevel=.004):
    vs=[];fs=[];v=segments+1;N=v*len(rings)
    for side in (0,1):
        for y,rx,rz,cx,cz in rings:
            for k in range(v):
                a=math.radians(theta0+(theta1-theta0)*k/segments)
                vs.append((cx+(rx-thick*side)*math.cos(a),y,cz+(rz-thick*side)*math.sin(a)))
    for side in (0,1):
        b=side*N
        for i in range(len(rings)-1):
            for k in range(segments):
                face=(b+i*v+k,b+i*v+k+1,b+(i+1)*v+k+1,b+(i+1)*v+k)
                fs.append(face if side==0 else face[::-1])
    for i in range(len(rings)-1):
        fs.append((i*v,(i+1)*v,(i+1)*v+N,i*v+N))
        fs.append((i*v+segments,i*v+segments+N,(i+1)*v+segments+N,(i+1)*v+segments))
    for i in (0,len(rings)-1):
        for k in range(segments):fs.append((i*v+k,i*v+k+1,i*v+k+1+N,i*v+k+N))
    return mesh(name,vs,fs,mat,j,False,bevel)

def top_bolt(name,x,y,z,r=.008):
    return cyl(name,(x,y,z-.002),(x,y,z+.010),r,"Dull brass edge",ROOT,v=6,bevelw=.002)
def side_bolt(name,sig,y,z,r=.007):
    return cyl(name,(sig*.133,y,z),(sig*.145,y,z),r,"Silver machining",ROOT,v=6,bevelw=.002)

# Tapering forearm under-body; rear origin and pump/cuff rear opening physically layered.
long_shell("Saqr FPP • carbon core underframe",[(.018,.099,.073,0,-.007),(.055,.118,.093,0,-.006),(.136,.125,.102,0,-.010),(.255,.113,.094,0,-.014),(.358,.083,.076,0,-.010),(.420,.061,.060,0,-.006)],"Milled graphite",ROOT,20,.72)
sector("Saqr FPP • hollow rear articulated cuff",[(.004,.116,.091,0,-.008),(.018,.130,.108,0,-.008),(.055,.131,.111,0,-.008),(.075,.118,.092,0,-.008)],0,360,"Saqr camera teal titanium",ROOT,.021,24,.004)
long_shell("Dark recessed carbon sleeve",[(.004,.089,.064,0,-.008),(.027,.096,.075,0,-.008),(.047,.103,.081,0,-.008)],"Undersuit ▪ carbon weave",ROOT,16,.78,.003)
tor("Cuff protective ring",(0,.026,-.008),.106,.009,"Satin gunmetal",ROOT,axis="Y",seg=24,small=6)
for sig in (-1,1):
    # Curved side armor sectors wrap around core, not primitive top box.
    theta=(0,83) if sig>0 else (97,180)
    sector("Saqr FPP • glazed forearm side casing",[(.073,.128,.100,0,-.010),(.105,.138,.111,0,-.008),(.203,.137,.112,0,-.014),(.314,.110,.089,0,-.010),(.375,.079,.070,0,-.004)],*theta,"Saqr camera teal ceramic",ROOT,.018,7,.006)
    btheta=(-73,-8) if sig>0 else (188,253)
    sector("Saqr FPP • lower protective shell",[(.084,.124,.100,0,-.01),(.165,.134,.109,0,-.013),(.280,.108,.092,0,-.012),(.355,.080,.077,0,-.008)],*btheta,"Satin gunmetal",ROOT,.015,6,.005)
    # Side inset bronze panel and visible vent slats.
    for k in range(4):
        y=.121+k*.037; x=sig*(.131-.009*k/4)
        box("Side heat sink dark opening",(x,y,-.004),(.012,.024,.046),"Milled graphite",ROOT,.004,rot=(0,sig*.04,0))
        box("Raised bronze vent rib",(x+sig*.008,y,-.005),(.009,.014,.039),"Oxidized bronze",ROOT,.003)
    for yy,zz in ((.098,.035),(.274,.035),(.105,-.032)):side_bolt("Service cover bolt",sig,yy,zz)
    # Exposed narrow hydraulic return line seats in channel near wrist.
    tube("Recessed return conduit",[(sig*.10,.067,-.061),(sig*.120,.120,-.070),(sig*.108,.243,-.080),(sig*.081,.345,-.058),(sig*.064,.409,-.034)],.012,"Undersuit ▪ carbon weave",ROOT,10)
    cyl("Visible front actuator rod",(sig*.082,.29,-.045),(sig*.062,.407,-.036),.014,"Silver machining",ROOT,v=12,bevelw=.002)
    sector("Oxidized forward wrist rail",[(.311,.105,.080,0,-.007),(.346,.092,.079,0,-.006),(.401,.072,.064,0,-.005)],*theta,"Oxidized bronze",ROOT,.013,5,.004)
# Sculpted split dorsal plates frame the recessed energy lens, broad amber lens is contained.
def rear_top(x,y):return (x,y,.112+.105*(y-.076))
def front_top(x,y):return (x,y,.122-.27*(y-.275))
dorsal_plate("Rear pale armor keystone",[rear_top(x,y) for x,y in [(-.089,.076),(.087,.076),(.075,.135),(.047,.160),(-.047,.160),(-.075,.132)]],"Saqr camera teal ceramic",ROOT,.019,.005)
dorsal_plate("Forward pale armor keystone",[front_top(x,y) for x,y in [(-.043,.275),(.043,.275),(.082,.301),(.072,.351),(.038,.372),(-.035,.372),(-.074,.346),(-.080,.301)]],"Saqr camera teal ceramic",ROOT,.019,.005)
# Octagonal mounting recess and physical ring, lens faces up (+Z in Blender).
cyl("Spark lens ceramic carrier",(0,.215,.086),(0,.215,.107),.076,"Glazed ceramic bone",ROOT,v=12,bevelw=.004)
cyl("Graphite insulated lens socket",(0,.215,.102),(0,.215,.121),.066,"Milled graphite",ROOT,v=16,bevelw=.004)
tor("Oxidized spark containment ring",(0,.215,.125),.054,.011,"Oxidized bronze",ROOT,axis="Z",seg=28,small=8)
cyl("Contained amber spark window",(0,.215,.113),(0,.215,.129),.043,"Amber spark",ROOT,v=24,bevelw=.004)
# Smaller dark radial dividing fins visually protect the light without obscuring amber.
for k in range(6):
    a=k*math.pi/3
    x=.062*math.cos(a);y=.215+.062*math.sin(a)
    top_bolt("Containment ring captive stud",x,y,.123,.0052)
# Two small energy filament slits on shoulder-side plate, never a huge flat glow.
for sig in (-1,1):
    dorsal_plate("Narrow side status filament",[(sig*.076,.185,.103),(sig*.098,.193,.094),(sig*.094,.236,.095),(sig*.074,.235,.103)],"Amber spark",ROOT,.005,.002)
    top_bolt("Casing fastener",sig*.07,.094,rear_top(0,.094)[2],.007)
    top_bolt("Wrist armor fastener",sig*.057,.332,front_top(0,.332)[2],.006)
# Engraved attempt marks on the left visible shoulder edge; real fine surface cuts.
for k in range(11):
    xx=-.067+(k%6)*.011; yy=.094+(k//6)*.022
    dorsal_plate("Attempt ledger tally",[(x,y,rear_top(x,y)[2]+.002) for x,y in [(xx,yy),(xx+.003,yy),(xx+.006,yy+.018),(xx+.002,yy+.018)]],"Milled graphite",ROOT,.0015,.0007)
# Intentional surface abrasion stripes on the rear and fore plate.
for sig in (-1,1):
    dorsal_plate("Worn ceramic edge abrasion",[(x,y,rear_top(x,y)[2]+.0018) for x,y in [(sig*.083,.082),(sig*.073,.084),(sig*.062,.10),(sig*.065,.103)]],"Satin gunmetal",ROOT,.002,.001)
    dorsal_plate("Brass wear-darkened spur",[(x,y,front_top(x,y)[2]+.0018) for x,y in [(sig*.063,.320),(sig*.056,.317),(sig*.048,.333),(sig*.053,.336)]],"Satin gunmetal",ROOT,.002,.001)

# Wrist joint with compact cuff and segmented fabric bellows.
long_shell("Wrist armored bearing",[(.384,.064,.060,0,-.008),(.401,.075,.067,0,-.007),(.419,.072,.064,0,-.006),(.446,.055,.050,0,-.006)],"Satin gunmetal",wrist,16,.78,.003)
for k in range(3):tor("Wrist flexible gasket",(0,.407+k*.011,-.007),.052,.0065,"Undersuit ▪ carbon weave",wrist,axis="Y",seg=16,small=6)
# Human-like robotic right hand: palm and opposable thumb, three mechanical fingers matching Saqr rig.
long_shell("Mechanical palm carbon core",[(.435,.050,.045,0,-.006),(.462,.082,.051,0,-.011),(.510,.091,.051,0,-.013),(.548,.075,.043,0,-.011)],"Undersuit ▪ carbon weave",palm,16,.65,.004)
dorsal_plate("Saqr palm ceramic dorsal guard",[(-.055,.443,.054),(.055,.443,.054),(.087,.475,.054),(.079,.524,.052),(.055,.543,.050),(-.055,.543,.050),(-.081,.520,.052),(-.087,.478,.054)],"Glazed ceramic bone",palm,.017,.005)
dorsal_plate("Palm raised bronze service chevron",[(-.032,.479,.057),(.032,.479,.057),(.042,.494,.057),(.027,.511,.056),(-.027,.511,.056),(-.042,.494,.057)],"Oxidized bronze",palm,.009,.003)
for sig in (-1,1):
    cyl("Palm side tendon",(sig*.074,.467,-.004),(sig*.081,.526,-.004),.012,"Oxidized bronze",palm,v=10,bevelw=.002)
for ki,x in enumerate((-.052,0,.052)):
    # independent finger base and second link.
    f=A.jt("Finger.%d.Base"%(ki+1),(x,.532,-.006),palm)
    tip=A.jt("Finger.%d.Tip"%(ki+1),(x,.586,-.014),f)
    ell("Finger %d knuckle"%(ki+1),(x,.538,-.002),(.044,.048,.047),"Satin gunmetal",f,16,8)
    long_shell("Finger segment proximal",[(.541,.020,.022,x,-.006),(.559,.019,.022,x,-.008),(.584,.017,.018,x,-.014)],"Milled graphite",f,12,.70,.003)
    dorsal_plate("Ivory knuckle pad",[(x-.020,.537,.019),(x+.020,.537,.019),(x+.018,.566,.018),(x-.017,.573,.018)],"Glazed ceramic bone",f,.010,.004)
    ell("Finger articulation bearing",(x,.587,-.014),(.035,.034,.035),"Oxidized bronze",tip,12,8)
    # Pinch curve angles down; actual volume and proper rounded fingertip.
    cyl("Second phalanx",(x,.586,-.014),(x,.616,-.033),.016,"Undersuit ▪ carbon weave",tip,r2=.014,v=12,bevelw=.003)
    long_shell("Finger padded tip",[(.604,.015,.014,x,-.024),(.624,.016,.014,x,-.040),(.640-.007*(ki%2==1),.011,.011,x,-.044)],"Satin gunmetal",tip,12,.75,.003)
    dorsal_plate("Finger polished edge",[(x-.013,.597,-.002),(x+.013,.597,-.002),(x+.011,.618,-.020),(x-.011,.618,-.020)],"Oxidized bronze",tip,.006,.002)
# Thumb on medial (left) side of right palm; true separate pivots, inward thumb curls naturally.
th=A.jt("Thumb.Base",(-.072,.468,-.020),palm)
thtip=A.jt("Thumb.Tip",(-.111,.511,-.038),th)
ell("Thumb base joint",(-.072,.475,-.019),(.048,.049,.050),"Satin gunmetal",th,16,10)
cyl("Thumb proximal",(-.079,.476,-.020),(-.112,.511,-.038),.021,"Milled graphite",th,r2=.019,v=12,bevelw=.004)
dorsal_plate("Thumb ivory shield",[(-.097,.471,.002),(-.066,.478,.006),(-.090,.513,-.017),(-.126,.513,-.021)],"Glazed ceramic bone",th,.010,.003)
ell("Thumb joint",(-.111,.511,-.038),(.039,.040,.044),"Oxidized bronze",thtip,14,8)
cyl("Thumb curled terminal",(-.111,.511,-.038),(-.101,.553,-.054),.018,"Milled graphite",thtip,r2=.015,v=12,bevelw=.004)
ell("Thumb contact pad",(-.101,.553,-.054),(.028,.034,.031),"Satin gunmetal",thtip,14,8)

def hooks(_typ):
    # Rigid hand articulation, with gameplay owning the overall camera gear recoil.
    durations=dict(Idle=60,Strike=24,Magnet=36,Pulse=30,Shield=30)
    for key,o in A.JOINTS.items():
        base_r=tuple(o.rotation_euler);base_l=tuple(o.location)
        for clip,count in durations.items():
            ad=o.animation_data_create();ac=bpy.data.actions.new(clip+" • "+key);ad.action=ac
            for t in (0,.20,.5,.75,1):
                frame=1+round((count-1)*t);w=math.sin(math.pi*t)
                r=[0.,0.,0.];l=[0.,0.,0.]
                is_f=key.startswith("Finger.");is_t=key.startswith("Thumb.")
                if clip=="Idle":
                    if is_f:r[0]=.022*math.sin(2*math.pi*t)
                    if key=="Wrist":r[0]=.012*math.sin(t*2*math.pi)
                if clip=="Strike":
                    q=math.sin(math.pi*t)**2
                    if is_f:r[0]=-.52*q if key.endswith("Base") else -.60*q
                    if is_t:r[0]=-.26*q;r[2]=-.14*q
                    if key=="Wrist":r[0]=-.15*q
                if clip=="Magnet":
                    q=w
                    if is_f:
                        i=int(key.split(".")[1]);r[0]=.25*q if key.endswith("Base") else .36*q
                        if key.endswith("Base"):r[2]=(i-2)*.15*q
                    if is_t:r[2]=.30*q
                    if key=="Wrist":r[0]=.11*q
                if clip=="Pulse":
                    q=w
                    if is_f:r[0]=.32*q if key.endswith("Base") else .17*q
                    if is_t:r[2]=.12*q
                    if key=="Wrist":r[0]=.10*q
                    if key=="Palm":r[0]=.11*q
                if clip=="Shield":
                    q=w
                    if is_f:r[0]=-.27*q if key.endswith("Base") else -.40*q
                    if is_t:r[0]=-.16*q
                    if key=="Wrist":r[1]=.18*q;r[0]=-.08*q
                o.rotation_euler=[base_r[j]+r[j] for j in range(3)];o.location=[base_l[j]+l[j] for j in range(3)]
                o.keyframe_insert("rotation_euler",frame=frame);o.keyframe_insert("location",frame=frame)
            ad.action=None;track=ad.nla_tracks.new();track.name=clip;strip=track.strips.new(clip,1,ac);strip.name=clip;strip.extrapolation="NOTHING"
            o.rotation_euler=base_r;o.location=base_l
    A.SC.render.fps=30
A.hooks=hooks
A.export_current("hero_gauntlet","gauntlet")

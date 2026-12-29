"""Asymmetric support forearm and continuous right sleeve, authored for Saqr.
Blender +Y is forward, glTF -Z is forward. Reuse original Saqr material library.
"""
import os, math, importlib.util
from pathlib import Path
import bpy
HERE=Path(__file__).resolve().parent
os.environ["SCRAP_ACTORS"]="__BILATERAL_ONLY__"
os.environ.setdefault("SCRAP_CHARACTER_OUT",str(HERE.parents[1]/"game/assets/characters"))
spec=importlib.util.spec_from_file_location("author",HERE/"build_characters.py")
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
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
box=A.box;ell=A.ell;cyl=A.cylinder;mesh=A.mesh;tube=A.tube;tor=A.torus
def shell(name,rings,mat,j,sides=16,power=.73):
    v=[];f=[]
    for y,rx,rz,cx,cz in rings:
        for n in range(sides):
            a=2*math.pi*n/sides;co,si=math.cos(a),math.sin(a)
            v.append((cx+rx*math.copysign(abs(co)**power,co),y,cz+rz*math.copysign(abs(si)**power,si)))
    f.append(tuple(reversed(range(sides))))
    for i in range(len(rings)-1):
        for k in range(sides):f.append((i*sides+k,i*sides+(k+1)%sides,(i+1)*sides+(k+1)%sides,(i+1)*sides+k))
    f.append(tuple(range((len(rings)-1)*sides,len(rings)*sides)))
    return mesh(name,v,f,mat,j,True,.003)
def plate(name,points,mat,j,thick=.012):
    n=len(points);v=[(x,y,z-thick) for x,y,z in points]+points
    f=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,v,f,mat,j,False,.002)
def sleeve(j,side):
    shell("Continuous padded undersuit",[(-.46,.128,.10,0,-.20),(-.35,.126,.105,0,-.15),(-.20,.116,.097,0,-.076),(-.07,.102,.081,0,-.015),(.042,.100,.074,0,-.008)],"Undersuit ▪ carbon weave",j)
    for y,z,r in [(-.31,-.135,.117),(-.23,-.09,.112),(-.145,-.049,.106)]:
        tor("Flexible textile seam",(0,y,z),r,.006,"Milled graphite",j,axis="Y",seg=16,small=4)
    shell("Layered forearm cuff",[(-.09,.112,.083,0,-.024),(-.05,.117,.088,0,-.013),(.015,.117,.087,0,-.008),(.04,.100,.075,0,-.008)],"Saqr camera teal titanium",j)
    tube("Stitched sleeve rail",[(side*.083,-.42,-.18),(side*.09,-.25,-.09),(side*.086,-.10,-.022)],.006,"Satin gunmetal",j,6)
A.start("hero_sleeve_extension")
sleeve(A.ROOT,1)
A.hooks=lambda _typ:None
A.export_current("hero_sleeve_extension","viewmodel")
A.start("hero_support_hand")
r=A.ROOT
sleeve(r,-1)
shell("Support sleeve core",[(.018,.096,.079,0,-.006),(.095,.113,.092,0,-.004),(.22,.106,.094,0,-.009),(.34,.077,.068,0,-.005),(.405,.057,.055,0,-.006)],"Milled graphite",r)
plate("Asymmetric ceramic support spine",[(-.085,.075,.084),(.035,.055,.085),(.088,.115,.090),(.068,.25,.090),(.037,.336,.058),(-.045,.31,.063),(-.09,.19,.093)],"Saqr camera teal ceramic",r,.022)
plate("Receiver graphite recess",[(-.055,.13,.11),(.039,.107,.105),(.067,.157,.106),(.047,.247,.105),(-.047,.263,.11)],"Milled graphite",r,.013)
# Side armor unfolds over curved industrial rails, with chipped routing marks.
for side in (-1,1):
    plate("Curved side rail",[ (side*.068,.055,.066),(side*.107,.093,.045),(side*.115,.163,.045),(side*.100,.246,.047),(side*.071,.285,.059),(side*.059,.225,.080),(side*.071,.11,.09)],"Saqr camera teal titanium",r,.018)
    for k in range(3):
        y=.085+k*.045;x=side*(.095-k*.004)
        box("Inset side vent",(x,y,.056),(.014,.025,.009),"Satin gunmetal",r,.003)
for i in range(4):
    x=-.036+i*.023
    plate("Receiver status line",[(x,.143,.116),(x+.011,.141,.116),(x+.011,.208,.116),(x,.213,.116)],"Cyan beacon",r,.004)
for s in (-1,1):
    tube("External force limiter line",[(s*.092,.09,.003),(s*.104,.18,-.019),(s*.079,.31,-.022),(s*.058,.403,-.028)],.010,"Oxidized bronze",r,8)
    for y in (.09,.28):
        cyl("Ceramic captive fastener",(s*.055,y,.085),(s*.055,y,.099),.008,"Silver machining",r,v=6)
tor("Left wrist retaining ring",(0,.39,-.006),.063,.008,"Satin gunmetal",r,axis="Y",seg=20,small=5)
w=A.jt("Wrist",(0,.397,-.006));p=A.jt("Palm",(0,.435,-.009),w)
shell("Glove palm",[(.404,.058,.052,0,-.009),(.436,.074,.047,0,-.012),(.491,.087,.040,0,-.013),(.523,.078,.034,0,-.011)],"Undersuit ▪ carbon weave",p)
plate("Support palm plate",[(-.06,.438,.037),(.062,.437,.038),(.077,.482,.029),(.05,.512,.027),(-.058,.507,.029),(-.078,.473,.033)],"Saqr camera teal titanium",p,.013)
plate("Pale knuckle bridge",[(-.061,.477,.039),(.060,.477,.039),(.051,.503,.036),(-.052,.505,.036)],"Glazed ceramic bone",p,.009)
for i,x in enumerate((-.059,-.019,.022,.061)):
    y=.518+(.009 if i in (1,2) else 0)
    base=A.jt("Finger.%d.Base"%(i+1),(x,y,-.013),p)
    tip=A.jt("Finger.%d.Tip"%(i+1),(x,y+.049,-.023),base)
    ell("Finger bearing",(x,y,-.012),(.038,.039,.038),"Oxidized bronze",base,12,6)
    cyl("Glove proximal digit",(x,y,-.013),(x,y+.05,-.024),.016,"Milled graphite",base,r2=.013,v=10)
    plate("Glazed knuckle protection",[(x-.015,y+.003,.003),(x+.015,y+.003,.003),(x+.012,y+.037,-.002),(x-.012,y+.038,-.002)],"Glazed ceramic bone",base,.008)
    cyl("Distal mechanical digit",(x,y+.049,-.023),(x,y+.080,-.046),.014,"Satin gunmetal",tip,r2=.012,v=10)
    ell("Digit contact pad",(x,y+.080,-.045),(.024,.029,.026),"Undersuit ▪ carbon weave",tip,10,6)
th=A.jt("Thumb.Base",(.073,.455,-.016),p);tt=A.jt("Thumb.Tip",(.11,.493,-.038),th)
ell("Thumb bearing",(.075,.457,-.018),(.044,.043,.043),"Oxidized bronze",th,12,8)
cyl("Opposable proximal thumb",(.075,.457,-.018),(.11,.493,-.038),.019,"Milled graphite",th,r2=.016,v=12)
cyl("Opposable distal thumb",(.11,.493,-.038),(.095,.535,-.053),.016,"Satin gunmetal",tt,r2=.013,v=10)
ell("Thumb contact pad",(.095,.535,-.053),(.026,.03,.029),"Undersuit ▪ carbon weave",tt,12,7)
def hooks(_):
    for key,o in A.JOINTS.items():
        if key.startswith("Finger") and key.endswith("Base"):
            i=int(key.split(".")[1]);o.rotation_euler.x=.075;o.rotation_euler.z=(i-2.5)*.10
        br=tuple(o.rotation_euler);bl=tuple(o.location)
        for clip,count in dict(Idle=60,Strike=24,Magnet=36,Pulse=30,Shield=30).items():
            ad=o.animation_data_create();ac=bpy.data.actions.new(clip+" | support | "+key);ad.action=ac
            for t in (0,.2,.5,.75,1):
                frame=1+round((count-1)*t);q=math.sin(math.pi*t);rr=[0.,0.,0.]
                if key.startswith("Finger"):
                    if clip=="Idle":rr[0]=-.04*math.sin(2*math.pi*t)
                    elif clip=="Strike":rr[0]=-.26*q
                    elif clip=="Shield":rr[0]=-.47*q
                    else:rr[0]=.22*q
                    if clip in ("Pulse","Magnet") and key.endswith("Base"):rr[2]=(int(key.split(".")[1])-2.5)*.09*q
                if key=="Wrist":
                    rr[0]=dict(Idle=.0,Strike=-.13,Magnet=.15,Pulse=.21,Shield=-.27)[clip]*q
                    rr[1]=.15*q if clip=="Shield" else -.08*q
                if key.startswith("Thumb"):rr[0]=-.22*q if clip in ("Shield","Strike") else .10*q
                o.rotation_euler=[br[i]+rr[i] for i in range(3)]
                o.keyframe_insert("rotation_euler",frame=frame);o.keyframe_insert("location",frame=frame)
            ad.action=None;track=ad.nla_tracks.new();track.name=clip;strip=track.strips.new(clip,1,ac);strip.name=clip;strip.extrapolation="NOTHING"
            o.rotation_euler=br;o.location=bl
    A.SC.render.fps=30
A.hooks=hooks
A.export_current("hero_support_hand","viewmodel")

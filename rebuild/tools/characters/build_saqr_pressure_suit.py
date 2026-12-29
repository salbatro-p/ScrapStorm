"""Saqr pressure suit: original industrial rescue/salvage design.
Maintains original fifteen rigid meshes, joint hierarchy and rest pivots so
camera, contact gait and Foldframe continue to work. Does not use any VESPER
or ISFET models, textures, animations or third-party geometry.
"""
import os,math,importlib.util
from pathlib import Path
HERE=Path(__file__).resolve().parent
os.environ["SCRAP_ACTORS"]="__SAQR_SUIT_AUTHOR_ONLY__"
os.environ.setdefault("SCRAP_CHARACTER_OUT",str(HERE.parents[1]/"game/assets/characters"))
spec=importlib.util.spec_from_file_location("author",HERE/"build_characters.py")
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
from math import pi,cos,sin
A.start("hero")
R=A.ROOT
ell=A.ell;mesh=A.mesh;box=A.box;cyl=A.cylinder;tube=A.tube;tor=A.torus;plate=A.plate
def shell(n,rings,mat,j=None,v=16,power=.78,smooth=True,w=0):
    # Smooth rings carry silhouette; adding bevel to every ring would
    # multiply tiny geometry without perceptible character-scale detail.
    return A.shell(n,rings,mat,j,v,power,smooth,0)
# Color contrast is distributed by function: pressure garment, hardened
# ceramic shell, bronze mechanical edges, restrained safety light.
A.paint("Saqr blue graphite pressure textile","89969A",.05,.86,grain=True)
A.paint("Saqr worn blue-black webbing","56616A",.03,.87,grain=True)
A.paint("Saqr weathered sandstone ceramic","D3C9AD",.24,.51,grain=True)
A.paint("Saqr ochre enamel hazard edge","C78C46",.26,.53,grain=True)
A.paint("Saqr oxidized teal titanium","6B9698",.65,.47,grain=True)
T="Saqr blue graphite pressure textile";W="Saqr worn blue-black webbing";C="Saqr weathered sandstone ceramic";O="Saqr ochre enamel hazard edge";U="Saqr oxidized teal titanium";M="Satin gunmetal";B="Oxidized bronze";S="Silver machining";E="Amber spark"
head=A.jt("Head",(0,0,1.545));torso=A.jt("Torso",(0,0,.93))
# Sculpted multi-ring segments on body or helmet: real curved overlapping shell,
# not a flat plate with a box behind it.
def band(name,rings,a0,a1,mat,j,n=12,thick=.012):
    v=[];f=[];m=n+1;N=m*len(rings)
    for inner in (0,1):
        for z,rx,ry,cx,cy in rings:
            for i in range(m):
                a=math.radians(a0+(a1-a0)*i/n)
                # Offset curved armor from the pressure garment: avoid coplanar shell
                # intersections and ensure clean edges even over superellipse cloth.
                outer_rx=rx*1.065+.003;outer_ry=ry*1.065+.003
                v.append((cx+(outer_rx-inner*thick)*cos(a),cy+(outer_ry-inner*thick)*sin(a),z))
    for inner in (0,1):
        b=inner*N
        for r in range(len(rings)-1):
            for i in range(n):
                face=(b+r*m+i,b+r*m+i+1,b+(r+1)*m+i+1,b+(r+1)*m+i)
                f.append(face if inner==0 else face[::-1])
    for r in range(len(rings)-1):
        f.extend([(r*m,(r+1)*m,(r+1)*m+N,r*m+N),(r*m+n,r*m+n+N,(r+1)*m+n+N,(r+1)*m+n)])
    for r in (0,len(rings)-1):
        for i in range(n):f.append((r*m+i,r*m+i+1,r*m+i+1+N,r*m+i+N))
    return mesh(name,v,f,mat,j,True,0)
def seam(name,pts,mat,j,r=.004):return tube(name,pts,r,mat,j,7)
# Pressure pelvis, torso, layered abdominals: broad shoulder taper to waist.
shell("Pressure suit pelvic garment",[(.78,.135,.104),(.84,.197,.131),(.95,.199,.129),(.994,.158,.11)],T,R,24,.94,True,.004)
band("Waist load belt",[(.875,.2,.139,0,0),(.918,.204,.142,0,0),(.945,.185,.13,0,0)],0,360,W,R,20,.009)
plate("Offset locking belt clasp",-.047,.143,.911,.048,.032,.023,B,R,w=.005)
for sig in (-1,1):
    band("Hip sliding suit pad",[(.795,.151,.116,0,0),(.86,.203,.14,0,0),(.932,.201,.137,0,0)],-60 if sig>0 else 122,45 if sig>0 else 235,U,R,8,.009)
    box("Waist emergency cartridge",(sig*.169,-.047,.90),(.054,.112,.114),M,R,.018)
shell("Continuous pressurized torso",[(.93,.146,.111),(1.015,.154,.116),(1.14,.173,.128),(1.29,.213,.141),(1.385,.224,.116),(1.45,.116,.086)],T,torso,28,.95,True,.004)
for z in (1.01,1.055,1.10,1.145):
    band("Overlapping abdominal articulation",[(z-.018,.158+(z-1.0)*.19,.120,0,0),(z+.009,.169+(z-1.0)*.19,.132,0,0),(z+.023,.16,.122,0,0)],22,158,U,torso,10,.008)
for sig in (-1,1):
    ar=(18,82) if sig>0 else (98,162)
    band("Curved breastplate ceramic panel",[(1.17,.161,.133,0,0),(1.235,.201,.155,0,0),(1.325,.229,.152,0,0),(1.393,.216,.133,0,0),(1.426,.144,.100,0,0)],*ar,C,torso,12,.018)
    seam("Load harness seam",[(sig*.065,.12,1.423),(sig*.144,.126,1.365),(sig*.166,.139,1.27),(sig*.127,.127,1.165)],W,torso,.008)
    for z in (1.19,1.22,1.25):box("Recessed suit manifold grille",(sig*.167,.105,z),(.05,.013,.012),M,torso,.003)
# Actual scratched finish edge marks, not separate glowing decoration.
for sig in (-1,1):
    for k in range(3):
        x=sig*(.105+k*.021);z=1.34-k*.028
        seam("Chest plate wear incision",[(x,.132,z),(x+sig*.012,.132,z-.009)],B,torso,.0016)
# Chest has a distinct vertical heart cassette, no giant round reactor target.
plate("Spark cassette receiver",0,.151,1.284,.070,.105,.026,M,torso,shape=[(-.72,-1),(.72,-1),(1,-.67),(.80,.8),(.4,1),(-.40,1),(-.80,.8),(-1,-.67)],w=.008)
plate("Spark seal",0,.169,1.286,.035,.077,.015,B,torso,w=.005)
plate("Vertical pressure cell window",0,.180,1.286,.014,.058,.010,E,torso,w=.002)
for x in (-.052,.052):
    for z in (1.245,1.33):A.bolt("Cassette captive fastener",x,.169,z,.0055,torso,mat=S)
# Helmet: full-shell tapered industrial salvage respirator, panoramic smoked
# curved visor, head has no eyes, mouth or flat toy-like circular "ears".
shell("Sealed head inner shell",[(1.533,.085,.075,0,0),(1.565,.103,.095,0,0),(1.62,.127,.107,0,-.005),(1.69,.126,.115,0,-.005),(1.755,.099,.091,0,-.012),(1.786,.043,.055,0,-.015)],M,head,32,.93,True,.004)
band("Sculpted helmet crown and backplate",[(1.566,.111,.104,0,-.007),(1.622,.137,.118,0,-.006),(1.705,.135,.121,0,-.002),(1.756,.112,.103,0,-.012),(1.783,.054,.065,0,-.015)],148,392,C,head,28,.015)
band("Visor peripheral pressure gasket",[(1.608,.128,.122,0,.0),(1.648,.141,.137,0,.008),(1.710,.137,.136,0,.008),(1.744,.110,.105,0,.002)],19,161,M,head,22,.014)
band("Panoramic smoked pressure visor",[(1.62,.126,.122,0,.006),(1.653,.138,.145,0,.011),(1.697,.135,.147,0,.007),(1.722,.121,.129,0,.004)],26,154,"Dark glass",head,24,.01)
# Light trace lies beneath brow, deliberately narrow and interrupted.
band("Amber reflective brow trace",[(1.716,.128,.142,0,.005),(1.722,.124,.136,0,.005)],54,126,E,head,12,.003)
band("Raised protective helmet brow",[(1.728,.130,.132,0,.004),(1.745,.125,.124,0,-.005),(1.762,.104,.105,0,-.010)],15,165,C,head,24,.012)
# Chin guard is curved wedge with dual pressure valves, not a mouth.
band("Tapered reinforced respirator chin",[(1.547,.073,.098,0,.014),(1.57,.103,.119,0,.021),(1.616,.123,.111,0,.005)],18,162,U,head,20,.015)
for sig in (-1,1):
    seam("Temple visor fastening rail",[(sig*.111,.065,1.614),(sig*.130,.037,1.654),(sig*.125,.017,1.714),(sig*.103,.009,1.749)],B,head,.007)
    cyl("Flat angled temple fitting",(sig*.126,-.016,1.655),(sig*.14,-.016,1.655),.026,M,head,v=10,bevelw=.003)
    seam("Helmet contour abrasion",[(sig*.076,-.09,1.737),(sig*.09,-.075,1.728),(sig*.101,-.06,1.723)],S,head,.0024)
# Rear overpressure seam, inspection window: plate fits existing helmet
# envelope and is visible during ordinary shoulder-camera play.
band("Rear helmet rescue seal",[(1.575,.111,.112,0,-.009),(1.629,.14,.122,0,-.01),(1.705,.139,.127,0,-.006),(1.751,.104,.102,0,-.014)],244,296,M,head,10,.008)
box("Rear helmet pressure status",(0,-.145,1.674),(.031,.009,.016),E,head,.002)
# Neck bellows compress within rig.
cyl("Continuous flexible neck seal",(0,0,1.432),(0,0,1.562),.073,W,torso,r2=.067,v=20,bevelw=.004)
for z in (1.458,1.476,1.494,1.512,1.530):tor("Pressure neck bellows",(0,0,z),.086,.007,W,torso,axis="Z",seg=14,small=4)
# Sculpted compact rear life-support pack; tall split silhouette and indicator.
shell("Integrated rear life support",[(1.05,.073,.055,0,-.137),(1.11,.126,.072,0,-.153),(1.30,.153,.099,0,-.18),(1.41,.128,.078,0,-.142),(1.445,.075,.055,0,-.115)],U,torso,24,.85,True,.005)
for sig in (-1,1):
    band("Rear pack ceramic half shell",[(1.12,.132,.077,0,-.155),(1.28,.157,.107,0,-.18),(1.39,.135,.087,0,-.148),(1.43,.095,.06,0,-.126)],277 if sig>0 else 187,353 if sig>0 else 263,C,torso,12,.012)
    seam("External insulated cooling line",[(sig*.1,-.202,1.40),(sig*.157,-.18,1.31),(sig*.169,-.132,1.15),(sig*.13,-.071,1.08)],B,torso,.012)
    for z in (1.17,1.205,1.24):box("Exhaust louver",(sig*.1,-.263,z),(.062,.018,.014),M,torso,.004)
plate("Rear battery telltale",0,-.284,1.29,.025,.066,.013,M,torso,w=.004)
for i in range(3):box("Amber battery level",(0,-.294,1.25+.028*i),(.025,.009,.009),E,torso,.002)
# Legs and arms keep original pivot coordinates. Rounded tapered suit volumes
# meet visibly at flexible joint cuffs, hard plates do not float over black void.
for sig,side in [(-1,"L"),(1,"R")]:
    a=A.jt("Arm."+side,(sig*.249,0,1.38),torso)
    e=A.jt("Forearm."+side,(sig*.31,.006,1.145),a)
    h=A.jt("Hand."+side,(sig*.344,.015,.91),e)
    th=A.jt("Leg."+side,(sig*.108,0,.86))
    kn=A.jt("Shin."+side,(sig*.125,.006,.50),th)
    ft=A.jt("Foot."+side,(sig*.133,0,.125),kn)
    shell("Upper pressure sleeve",[(1.135,.059,.063,sig*.308,.004),(1.185,.068,.073,sig*.303,.002),(1.27,.078,.082,sig*.281,0),(1.358,.093,.092,sig*.258,0),(1.399,.072,.071,sig*.249,0)],T,a,20,.94,True,.004)
    # asymmetric pauldrons with curved open sector, bronze on lower edge
    band("Sculpted shoulder guard",[(1.29,.067,.074,sig*.28,0),(1.337,.094,.106,sig*.284,0),(1.405,.096,.105,sig*.273,0),(1.447,.049,.063,sig*.255,0)],-84 if sig>0 else 95,86 if sig>0 else 265,C if sig<0 else U,a,14,.011)
    seam("Shoulder shock rail",[(sig*.278,.085,1.438),(sig*.341,.077,1.38),(sig*.352,.029,1.316)],B,a,.008)
    ell("Sealed elbow articulation",(sig*.31,.006,1.145),(.13,.136,.115),W,e,18,9)
    for z in (1.13,1.149,1.168):tor("Elbow pressure folds",(sig*.31,.006,z),.054,.006,T,e,axis="Z",seg=16,small=5)
    shell("Tapered pressure forearm",[(.928,.045,.050,sig*.343,.014),(.973,.054,.062,sig*.337,.012),(1.048,.079,.082,sig*.327,.010),(1.119,.064,.068,sig*.315,.006),(1.148,.053,.055,sig*.31,.006)],T,e,20,.88,True,.003)
    band("Forearm armored receiver casing",[(.95,.053,.060,sig*.341,.013),(1.003,.074,.081,sig*.331,.01),(1.080,.088,.092,sig*.32,.007),(1.126,.066,.072,sig*.312,.006)],0,183,C,e,16,.015)
    if side=="R":
        cyl("Right arm spark socket",(sig*.325,.087,1.035),(sig*.325,.105,1.035),.039,B,e,v=12,bevelw=.004)
        cyl("Right arm amber spark",(sig*.325,.105,1.035),(sig*.325,.111,1.035),.026,E,e,v=12,bevelw=.002)
    else:
        plate("Left receiver ceramic seam",(sig*.327),.088,1.05,.048,.057,.018,M,e,w=.006)
        for i in range(4):box("Cyan support status line",(sig*.327-.025+i*.016,.103,1.05),(.009,.007,.066),"Cyan beacon",e,.0015)
        for i in range(11):box("Engraved prior attempt tally",(sig*.327-.022+(i%6)*.008,.088,1.108-(i//6)*.016),(.003,.004,.011),M,e,.001)
    shell("Wrist glove underlayer",[(.838,.036,.047,sig*.348,.018),(.864,.049,.047,sig*.346,.016),(.903,.041,.045,sig*.344,.016),(.935,.041,.043,sig*.344,.014)],W,h,16,.90)
    plate("Glove knuckle protector",sig*.348,.057,.877,.035,.038,.013,C,h,w=.006)
    for i in range(4):
        x=sig*.348+(i-1.5)*.021
        cyl("Glove finger", (x,.025,.862),(x,.039,.821-.004*(i%2)),.010,W,h,r2=.008,v=10,bevelw=.002)
        ell("Glove padded fingertip",(x,.045,.814-.004*(i%2)),(.016,.027,.021),T,h,8,6)
    cyl("Opposable thumb glove",(sig*.307,.026,.879),(sig*.303,.052,.847),.012,W,h,v=10,bevelw=.002)
    shell("Pressure suit thigh",[(.48,.069,.077,sig*.125,.0),(.55,.083,.090,sig*.124,.005),(.69,.101,.102,sig*.116,0),(.81,.103,.104,sig*.11,0),(.865,.083,.086,sig*.108,0)],T,th,24,.93,True,.004)
    band("Curved armored thigh",[(.57,.084,.092,sig*.124,0),(.66,.105,.108,sig*.119,0),(.77,.107,.112,sig*.11,0),(.819,.087,.094,sig*.11,0)],9,106,C,th,12,.012)
    band("Rear thigh textile kneepad reinforcement",[(.57,.083,.095,sig*.124,0),(.66,.103,.109,sig*.119,0),(.77,.107,.111,sig*.11,0),(.819,.087,.094,sig*.11,0)],210,325,U,th,10,.006)
    seam("Thigh outer webbing",( (sig*.171,-.055,.81),(sig*.194,-.044,.73),(sig*.181,-.049,.62)),W,th,.009)
    ell("Flexible knee underlayer",(sig*.125,.006,.50),(.153,.157,.145),W,kn,18,9)
    band("Sculpted impact knee pad",[(.465,.065,.092,sig*.125,.007),(.507,.088,.101,sig*.125,.011),(.557,.070,.081,sig*.125,.010)],10,170,B,kn,16,.015)
    shell("Lower pressure suit leg",[(.127,.055,.063,sig*.133,-.008),(.177,.075,.077,sig*.133,-.012),(.278,.088,.087,sig*.132,-.011),(.39,.09,.089,sig*.127,-.01),(.476,.068,.074,sig*.125,0),(.51,.062,.064,sig*.125,.006)],T,kn,22,.95,True,.003)
    band("Asymmetric shin ceramic reinforcement",[(.17,.071,.079,sig*.133,-.008),(.22,.084,.09,sig*.132,-.01),(.35,.096,.104,sig*.128,-.01),(.44,.082,.09,sig*.126,0)],12,158,U,kn,14,.013)
    band("Rear calf pressure reinforcement",[(.20,.079,.083,sig*.133,-.008),(.29,.092,.097,sig*.131,-.011),(.387,.093,.097,sig*.128,-.01),(.44,.078,.082,sig*.126,0)],208,328,C,kn,12,.006)
    seam("Tibial external energy rib",[(sig*.134,.07,.19),(sig*.13,.096,.29),(sig*.129,.084,.415)],C,kn,.010)
    for z in (.26,.286,.313):box("Shin relief vents",(sig*.13,.095,z),(.048,.008,.010),M,kn,.002)
    # Boot sole bottom at floor: do not alter stance geometry or rest pivot.
    shell("Insulated work boot sole",[(.004,.078,.133,sig*.134,.038),(.029,.085,.14,sig*.134,.037),(.048,.085,.14,sig*.134,.037)],W,ft,22,.80,True,.003)
    shell("Rounded pressure boot",[(.041,.083,.138,sig*.134,.038),(.077,.082,.139,sig*.134,.039),(.109,.078,.109,sig*.133,.018),(.15,.066,.078,sig*.133,-.006),(.176,.06,.065,sig*.133,-.01)],M,ft,24,.88,True,.003)
    band("Scuffed ceramic toe cap",[(.048,.084,.141,sig*.134,.038),(.082,.084,.141,sig*.134,.038),(.115,.073,.112,sig*.133,.017)],14,165,C,ft,14,.009)
    for z in (.138,.158):tor("Ankle flexible collar",(sig*.133,-.006,z),.062,.006,T,ft,axis="Z",seg=16,small=5)
    for y in (-.04,.03,.10):box("Work boot side lug",(sig*.198,y,.029),(.026,.055,.03),B,ft,.003)
A.export_current("hero","hero")

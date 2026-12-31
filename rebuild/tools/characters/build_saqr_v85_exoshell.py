"""Original Saqr exoshell visual candidate, V85 (not release art).
Closed sculpted panel surfaces, separate flexible compression joint volumes and
rigid exoskeleton parts, exact established 15-joint animation contract.
Blender Studio's production modeling workflow: silhouette first, then layered
hard-surface manufacture, meaningful panel lines and rig pose checks.
"""
import os,math,importlib.util
from pathlib import Path
HERE=Path(__file__).resolve().parent
os.environ["SCRAP_ACTORS"]="__SAQR_V85_AUTHOR_ONLY__"
os.environ.setdefault("SCRAP_CHARACTER_OUT",str(HERE.parents[1]/"game/assets/characters"))
spec=importlib.util.spec_from_file_location("author",HERE/"build_characters.py")
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
from math import sin,cos,pi
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bpy
A.start("hero");R=A.ROOT
for n,c,m,r in [
 ("Saqr V85 pressure textile","3C5058",.08,.83),
 ("Saqr V85 flexible dark weave","222D35",.03,.82),
 ("Saqr V85 aged desert ceramic","C7B89D",.23,.45),
 ("Saqr V85 petroleum titanium","456E76",.67,.37),
 ("Saqr V85 polished graphite","34444B",.73,.34),
 ("Saqr V85 warm metal edge","A08B63",.75,.36),
 ("Saqr V85 rescue enamel","B85F31",.28,.48),
 ("Saqr V85 silver machining","A5B1AF",.75,.29)]:
 A.paint(n,c,m,r,grain=True)
T="Saqr V85 pressure textile";W="Saqr V85 flexible dark weave";C="Saqr V85 aged desert ceramic";U="Saqr V85 petroleum titanium";M="Saqr V85 polished graphite";B="Saqr V85 warm metal edge";H="Saqr V85 rescue enamel";S="Saqr V85 silver machining";E="Amber spark";CY="Cyan beacon"
mesh=A.mesh;box=A.box;tube=A.tube;ell=A.ell;cyl=A.cylinder;tor=A.torus
BASE={}
fit_metrics={"radial_samples":0,"radial_adjusted":0,"max_adjustment":0.0}
def shell(n,rings,mat,j,v=36,power=.85):
 o=A.shell(n,rings,mat,j,v,power,True,0)
 bpy.context.view_layer.update()
 V=[o.matrix_world@v.co for v in o.data.vertices]
 F=[q.vertices[:] for q in o.data.polygons]
 BASE.setdefault(j.name,[]).append(BVHTree.FromPolygons(V,F))
 return o
def fit_radial(j,cx,cy,z,dx,dy,desired,th):
 direction=Vector((dx,dy,0)).normalized();c=Vector((cx,cy,z))
 near=[]
 for b in BASE.get(j.name,[]):
  point=b.ray_cast(c+direction*.60,-direction,.60)[0]
  if point is not None:near.append((point-c).dot(direction))
 if near:
  fit_metrics["radial_samples"]+=1
  new=max(desired,max(near)+th+.003)
  if new>desired+1e-8:
   fit_metrics["radial_adjusted"]+=1
   fit_metrics["max_adjustment"]=max(fit_metrics["max_adjustment"],new-desired)
  return new
 return desired
def interp(a,b,t):return a+(b-a)*t
def sculpt_panel(name,rings,a0,a1,mat,j,segments=32,th=.012,sculpt=.0,waist=.0):
 """Smooth closed curved shell with scalloped outline, small relief and real
 bevel cross-section. No planar billboards or random surface ornament."""
 # Each ring (z,rx,ry,cx,cy) defines an actual curved cross section.
 # Integrate tapered smooth boundaries and an inset lip on inner surface.
 v=[];f=[];N=segments+1;L=N*len(rings)
 for inside in (0,1):
  for k,(z,rx,ry,cx,cy) in enumerate(rings):
   h=k/max(1,len(rings)-1);fade=sin(pi*h)
   for q in range(N):
    u=q/segments;theta=math.radians(interp(a0,a1,u))
    border=sin(pi*u);shape=(border*fade)**.7
    # Arc ends pinch slightly inward giving subtle lip instead of a flat seam.
    dz=waist*cos(pi*(u-.5)*2)*fade
    r=1.0+sculpt*shape
    px=rx*r*cos(theta);py=ry*r*sin(theta);length=math.hypot(px,py)
    direction=Vector((px,py,0)).normalized()
    radius=fit_radial(j,cx,cy,z+dz,direction.x,direction.y,length,th)-inside*th
    v.append((cx+radius*direction.x,cy+radius*direction.y,z+dz))
 for side in range(2):
  b=side*L
  for k in range(len(rings)-1):
   for i in range(segments):
    q=(b+k*N+i,b+k*N+i+1,b+(k+1)*N+i+1,b+(k+1)*N+i);f.append(q if side==0 else q[::-1])
 for k in range(len(rings)-1):
  f.append((k*N,(k+1)*N,(k+1)*N+L,k*N+L))
  f.append((k*N+segments,k*N+segments+L,(k+1)*N+segments+L,(k+1)*N+segments))
 for k in (0,len(rings)-1):
  for i in range(segments):f.append((k*N+i,k*N+i+1,k*N+i+1+L,k*N+i+L))
 return mesh(name,v,f,mat,j,True,.0015)
def dorsal_plate(name,outline,mat,j,bulge=.016,th=.01,front=True):
 """Convex chamfered plate with multiple actual insets following its outline."""
 P=[Vector(p)for p in outline];center=sum(P,Vector())/len(P);sign=1 if front else -1
 vv=[];ff=[];N=len(P)
 for r,offset in [(0, -th),(.06,-th),(.06,0),(.19,bulge*.65),(.53,bulge),(.96,bulge*.84)]:
  for p in P:
   q=p.lerp(center,r);q.y+=sign*offset;vv.append(q)
 for k in range(5):
  for i in range(N):ff.append((k*N+i,k*N+(i+1)%N,(k+1)*N+(i+1)%N,(k+1)*N+i))
 ff.append(tuple(reversed(range(N))));ff.append(tuple(range(5*N,6*N)))
 return mesh(name,vv,ff,mat,j,True,.0009)
def line(name,pts,mat,j,r=.0035):return tube(name,pts,r,mat,j,10)
torso=A.jt("Torso",(0,0,.93));head=A.jt("Head",(0,0,1.545))
# Flexible body shape: wider chest and visibly broader pelvis, narrower
# midsection but not an exaggerated hourglass. Exact old joint pivots retained.
shell("Continuous pressure chassis",[(.79,.14,.104),(.825,.176,.12),(.88,.199,.143),(.94,.189,.133),(.995,.155,.115)],T,R,40,.88)
shell("Torso pressure liner",[(.925,.146,.115),(.967,.160,.122),(1.01,.168,.128),(1.075,.175,.136),(1.15,.191,.147),(1.235,.218,.153),(1.32,.222,.145),(1.395,.214,.115),(1.436,.132,.087),(1.459,.092,.075)],T,torso,44,.88)
# Integrated layered chest: central reinforced plate, split pectoral shells,
# angling back into collar. A real front silhouette rather than decals.
for side in (-1,1):
 ar=(13,83) if side>0 else (97,167)
 p=[(1.155,.185,.145,0,0),(1.185,.201,.161,0,0),(1.23,.224,.18,0,0),(1.29,.232,.180,0,0),(1.349,.235,.166,0,0),(1.395,.214,.135,0,0),(1.421,.153,.110,0,0)]
 sculpt_panel("Compound rescue chest shell",p,*ar,C,torso,32,.015,.035,.007)
 # High-contrast dark delineation and contrasting dark lower edge.
 p2=[(1.146,.185,.147,0,0),(1.17,.197,.16,0,0),(1.194,.212,.173,0,0)]
 sculpt_panel("Chest shell graphite lower overlap",p2,*ar,M,torso,24,.01,.005)
 line("Machined collar shoulder rail",[(side*.068,.086,1.449),(side*.123,.098,1.429),(side*.181,.105,1.395),(side*.212,.092,1.369)],M,torso,.013)
 # Lateral tapered inset plate gives distinctive industrial silhouette.
 outline=[(side*.15,.144,1.195),(side*.19,.122,1.225),(side*.214,.113,1.315),(side*.175,.157,1.33),(side*.157,.161,1.27)]
 dorsal_plate("Tapered rib armor insert",outline,U,torso,.008,.008)
 for i in range(3):
  line("Chest recessed vent boundary",[(side*.168,.158,1.219+i*.014),(side*.185,.147,1.216+i*.014)],M,torso,.003)
 for z in [1.207,1.321]:A.bolt("Chest service locking pin",side*.103,.179,z,.006,torso,mat=B)
# A compact, recessed central light with distinct (non-circular) shape.
dorsal_plate("Central ceramic sternum frame",[(-.052,.159,1.167),(.052,.159,1.167),(.068,.174,1.233),(.054,.180,1.358),(.027,.139,1.402),(-.027,.139,1.402),(-.054,.180,1.358),(-.068,.174,1.233)],M,torso,.008,.012)
dorsal_plate("Sternum copper wedge",[(-.027,.183,1.225),(.027,.183,1.225),(.036,.189,1.314),(.018,.179,1.354),(-.018,.179,1.354),(-.036,.189,1.314)],B,torso,.004,.006)
for x in (-.009,.009):line("Recessed vertical spark slit",[(x,.198,1.255),(x,.198,1.307)],E,torso,.003)
for side in (-1,1):
 line("Chest panel sculpted upper perimeter",[(side*.057,.167,1.385),(side*.107,.162,1.394),(side*.164,.146,1.382),(side*.205,.121,1.347)],M,torso,.004)
 line("Chest panel lower bronze trim",[(side*.063,.171,1.204),(side*.106,.174,1.191),(side*.153,.146,1.184)],B,torso,.003)
# Lower abdomen overlapping compression plates and substantial hips.
for k in range(3):
 z=1.005+k*.045;rx=.166+k*.005;ry=.13+k*.004
 sculpt_panel("Tapered abdomen support",[(z-.018,rx,ry,0,0),(z,rx+.01,ry+.015,0,0),(z+.027,rx+.008,ry+.011,0,0)],22,158,U,torso,30,.012,.02,.003)
sculpt_panel("Wide front rescue belt",[(.885,.201,.148,0,0),(.915,.203,.151,0,0),(.949,.191,.14,0,0)],12,168,M,R,36,.01,.01)
dorsal_plate("Belt central service latch",[(-.040,.15,.885),(.04,.15,.885),(.047,.16,.938),(-.047,.16,.938)],B,R,.007,.008)
for side in (-1,1):
 sculpt_panel("Swept ceramic pelvis side guard",[(.803,.148,.11,0,0),(.844,.19,.134,0,0),(.891,.208,.153,0,0),(.935,.194,.141,0,0)],-55 if side>0 else 118,58 if side>0 else 235,C,R,24,.01,.02,.005)
 box("Hip equipment slot",(side*.19,-.038,.873),(.044,.09,.115),M,R,.008)
# Helmet inspired by rescue/pressure engineering, no human or known franchise face.
# Small angular optical visor and protective sculpted chin/rim, coherent shell.
shell("Graphite helmet pressure liner",[(1.531,.071,.077,0,.006),(1.555,.092,.10,0,.01),(1.606,.118,.119,0,.005),(1.66,.125,.127,0,-.004),(1.718,.114,.111,0,-.016),(1.76,.081,.085,0,-.021),(1.782,.044,.046,0,-.026)],M,head,48,.78)
sculpt_panel("Swept helmet crown",[(1.555,.096,.108,0,0),(1.608,.124,.132,0,-.005),(1.663,.135,.139,0,-.008),(1.717,.124,.124,0,-.015),(1.757,.093,.089,0,-.024),(1.783,.046,.049,0,-.026)],141,399,C,head,48,.012,.025,.004)
sculpt_panel("Helmet optics broad gasket",[(1.608,.122,.129,0,.009),(1.637,.135,.153,0,.007),(1.687,.134,.156,0,.003),(1.715,.117,.134,0,-.002)],14,166,M,head,44,.010,.012,.004)
sculpt_panel("Deep smoked optical visor",[(1.628,.123,.141,0,.009),(1.645,.132,.159,0,.007),(1.676,.132,.163,0,.004),(1.704,.117,.143,0,-.001)],26,154,"Dark glass",head,44,.007,.015,.005)
sculpt_panel("Forward ocular armored brow",[(1.691,.125,.151,0,.003),(1.712,.129,.151,0,-.001),(1.737,.117,.132,0,-.008),(1.752,.097,.103,0,-.014)],14,166,C,head,42,.01,.03,.006)
# Subdued discontinuous amber scanning trace on true helmet surface.
for side in (-1,1):
 line("Angled amber optic slit",[(side*.018,.165,1.679),(side*.046,.161,1.684),(side*.081,.137,1.692)],E,head,.0026)
sculpt_panel("Angular chin guard",[(1.539,.075,.095,0,.017),(1.56,.094,.126,0,.028),(1.586,.119,.136,0,.019),(1.614,.126,.124,0,.008)],17,163,U,head,38,.012,.035,-.004)
for side in (-1,1):
 outline=[(side*.065,.121,1.552),(side*.091,.125,1.573),(side*.115,.095,1.618),(side*.089,.13,1.636),(side*.060,.145,1.602)]
 dorsal_plate("Visor hinge and jaw wedge",outline,M,head,.004,.007)
 line("Helmet cheek contour rail",[(side*.099,.111,1.577),(side*.129,.071,1.625),(side*.134,.031,1.684),(side*.114,-.020,1.729)],B,head,.004)
 for i in range(3):line("Chin intake seam",[(side*.044,.153,1.571+i*.010),(side*.072,.144,1.57+i*.01)],M,head,.002)
sculpt_panel("Cervical armor gasket",[(1.434,.075,.081,0,0),(1.465,.08,.084,0,0),(1.497,.076,.081,0,0),(1.534,.069,.074,0,0),(1.56,.067,.073,0,0)],0,360,W,torso,40,.008)
# Integrated broad neck yoke welded to upper torso shell. Avoid the long
# exposed straight neck tube/readability problem; head pivot unchanged.
sculpt_panel("Armored cervical yoke front",[(1.405,.163,.11,0,0),(1.435,.147,.102,0,0),(1.477,.119,.096,0,0),(1.51,.095,.088,0,0),(1.535,.082,.082,0,0)],8,172,U,torso,36,.012,.014)
sculpt_panel("Armored cervical yoke rear",[(1.412,.164,.12,0,-.012),(1.449,.14,.117,0,-.01),(1.48,.113,.099,0,0),(1.518,.089,.084,0,0),(1.532,.082,.079,0,0)],192,348,M,torso,36,.013,.01)
# Sculpted back-pack forms with narrow exhaust panels and rear status lights.
shell("Integrated life-support spine",[(1.025,.08,.048,0,-.14),(1.085,.116,.067,0,-.167),(1.15,.149,.09,0,-.178),(1.24,.157,.106,0,-.188),(1.33,.144,.094,0,-.168),(1.402,.104,.072,0,-.141),(1.448,.055,.044,0,-.101)],M,torso,42,.78)
for side in (-1,1):
 ar=(278,352) if side>0 else (188,262)
 sculpt_panel("Dorsal ceramic thermal shell",[(1.081,.115,.069,0,-.166),(1.15,.15,.096,0,-.177),(1.24,.162,.11,0,-.188),(1.33,.153,.101,0,-.168),(1.405,.112,.073,0,-.142)],*ar,C,torso,32,.014,.025,.007)
 line("Back pack continuous edge",[(side*.086,-.202,1.416),(side*.146,-.208,1.34),(side*.164,-.23,1.24),(side*.137,-.191,1.12)],U,torso,.010)
 for i in range(5):
  z=1.14+i*.024
  line("Dorsal machined cooling fin",[(side*.039,-.273,z),(side*.099,-.256,z+.003)],M,torso,.005)
dorsal_plate("Rear pressure telltale housing",[(-.032,-.293,1.18),(.032,-.293,1.18),(.044,-.282,1.32),(-.044,-.282,1.32)],U,torso,.006,.01,False)
for i in range(3):line("Rear amber pressure line",[(-.019,-.305,1.213+i*.021),(.019,-.305,1.213+i*.021)],E,torso,.0027)
# Arms / legs: actual contoured suit bulk instead of thin tubes.
for sig,side in [(-1,"L"),(1,"R")]:
 a=A.jt("Arm."+side,(sig*.249,0,1.38),torso);e=A.jt("Forearm."+side,(sig*.31,.006,1.145),a);h=A.jt("Hand."+side,(sig*.344,.015,.91),e)
 th=A.jt("Leg."+side,(sig*.108,0,.86));kn=A.jt("Shin."+side,(sig*.125,.006,.50),th);ft=A.jt("Foot."+side,(sig*.133,0,.125),kn)
 shell("Tapered deltoid/bicep liner",[(1.128,.055,.065,sig*.312,.006),(1.162,.068,.079,sig*.306,.006),(1.213,.083,.094,sig*.295,0),(1.27,.09,.099,sig*.281,0),(1.337,.102,.105,sig*.264,0),(1.393,.079,.09,sig*.251,0)],T,a,36,.86)
 # Shell sweeps from collar to shoulder, with two molded components instead of loose spheres.
 ar=(-65,100) if sig>0 else (80,245)
 sculpt_panel("Broad sculpted pauldron",[(1.304,.082,.089,sig*.284,0),(1.338,.111,.123,sig*.284,0),(1.375,.129,.130,sig*.282,0),(1.415,.117,.121,sig*.269,0),(1.461,.070,.082,sig*.254,0)],*ar,C if sig<0 else U,a,32,.014,.03,.007)
 sculpt_panel("Pauldron overlapping lower rail",[(1.276,.073,.083,sig*.287,0),(1.30,.094,.105,sig*.285,0),(1.329,.103,.113,sig*.282,0)],*ar,M,a,26,.012,.015)
 line("Shoulder impact rim",[(sig*.27,.077,1.443),(sig*.329,.075,1.427),(sig*.349,.058,1.376),(sig*.347,.038,1.332)],B,a,.006)
 sculpt_panel("Upper arm ceramic side guard",[(1.18,.067,.08,sig*.303,0),(1.227,.083,.094,sig*.294,0),(1.29,.091,.1,sig*.283,0)],-37 if sig>0 else 142,65 if sig>0 else 242,U if sig<0 else C,a,24,.012,.015)
 ell("Flexible elbow underlayer",(sig*.31,.006,1.145),(.136,.148,.13),W,e,28,16)
 for z in (1.128,1.145,1.163):tor("Elbow flex seal",(sig*.31,.006,z),.056,.005,W,e,axis="Z",seg=22,small=6)
 shell("Forearm pressure muscle",[(.93,.049,.051,sig*.343,.014),(.965,.062,.075,sig*.339,.012),(1.01,.083,.090,sig*.332,.01),(1.06,.093,.099,sig*.322,.008),(1.105,.075,.084,sig*.315,.007),(1.148,.055,.064,sig*.31,.006)],T,e,36,.83)
 sculpt_panel("Forearm receiver outer shell",[(.947,.058,.064,sig*.342,.013),(.978,.073,.082,sig*.337,.012),(1.035,.095,.106,sig*.326,.009),(1.08,.098,.108,sig*.321,.007),(1.118,.077,.084,sig*.314,.006),(1.136,.058,.068,sig*.31,.006)],-9,189,C if sig>0 else U,e,34,.014,.026,.004)
 sculpt_panel("Forearm inner cuff closure",[(.95,.058,.062,sig*.342,.014),(.986,.073,.083,sig*.338,.011),(1.02,.086,.095,sig*.331,.01)],186,351,M,e,26,.01,.01)
 # Hero equipment visual only: recessed light strip, not exposed mechanical function.
 if side=="R":
  dorsal_plate("Amber spark forearm sculpted plate",[(sig*.299,.124,.984),(sig*.362,.103,.984),(sig*.380,.116,1.060),(sig*.341,.139,1.10),(sig*.300,.133,1.07)],M,e,.008,.01)
  for i in range(3):line("Amber receiver status",[(sig*.309+i*.018,.144,1.025),(sig*.309+i*.018,.145,1.061)],E,e,.003)
 else:
  dorsal_plate("Asymmetric support receiver",[(-.372,.095,.991),(-.295,.115,.991),(-.288,.119,1.072),(-.347,.115,1.092)],M,e,.008,.01)
  for i in range(3):line("Cyan receiver status",[(-.354+i*.020,.124,1.02),(-.354+i*.020,.124,1.056)],CY,e,.0028)
 # Connected wrists and hand: five convergent sculpted glove digits with
 # rounded joint knuckles and ceramic dorsal scales, exact old hand pivot.
 shell("Continuous wrist/hand glove",[(.823,.047,.055,sig*.348,.018),(.851,.059,.061,sig*.346,.016),(.883,.060,.056,sig*.346,.016),(.914,.052,.051,sig*.344,.015),(.946,.047,.048,sig*.343,.014)],W,h,30,.9)
 sculpt_panel("Segmented palm dorsal armor",[(.841,.057,.062,sig*.347,.018),(.871,.063,.065,sig*.346,.016),(.905,.055,.059,sig*.344,.015)],18,162,C if sig>0 else U,h,22,.007,.01)
 for i in range(4):
  x=sig*.348+(i-1.5)*.026;L=.066-abs(i-1.5)*.008
  line("Continuous glove digit",[(x,.035,.846),(x,.041,.824),(x,.051,.85-L),(x,.063,.846-L)],W,h,.013)
  for z,y in [(.836,.045),(.810-(abs(i-1.5)*.003),.053)]:
   ell("Dorsal knuckle scale",(x,y+.006,z),(.025,.027,.021),C if sig>0 else U,h,16,9)
 line("Opposing thumb glove",[(sig*.314,.024,.887),(sig*.301,.037,.865),(sig*.309,.057,.844)],W,h,.014)
 ell("Thumb protection",(sig*.309,.05,.867),(.025,.024,.03),M,h,20,12)
 # Deliberate upper leg fuller silhouette.
 shell("Continuous upper leg liner",[(.48,.071,.077,sig*.125,0),(.53,.083,.092,sig*.125,.004),(.61,.099,.109,sig*.121,.005),(.72,.105,.116,sig*.116,0),(.81,.108,.11,sig*.11,0),(.862,.088,.095,sig*.108,0)],T,th,36,.90)
 sculpt_panel("Compound thigh outer shell",[(.555,.082,.089,sig*.124,.004),(.595,.098,.11,sig*.122,.004),(.66,.109,.117,sig*.118,.002),(.735,.112,.12,sig*.115,0),(.795,.105,.105,sig*.111,0),(.826,.09,.095,sig*.11,0)],13,137,C,th,28,.015,.02,.006)
 sculpt_panel("Thigh lower graphite inset",[(.547,.084,.092,sig*.124,.004),(.567,.092,.103,sig*.123,.004),(.599,.105,.114,sig*.122,.004)],13,137,M,th,26,.01,.02)
 line("Ceramic thigh sculpted divider",[(sig*.111,.12,.804),(sig*.111,.131,.74),(sig*.121,.123,.658),(sig*.125,.111,.603)],U,th,.0045)
 for k in range(3):
  yy=.108+k*.004;zz=.615+k*.025
  line("Recessed thigh service cut",[(sig*.146,yy,zz),(sig*.168,yy-.009,zz+.009)],M,th,.0027)
 sculpt_panel("Rear thigh shell",[(.57,.091,.104,sig*.124,0),(.65,.108,.113,sig*.119,0),(.75,.112,.119,sig*.115,0),(.813,.096,.105,sig*.11,0)],210,330,U,th,26,.012,.015)
 line("Thigh compression strap",[(sig*.171,-.058,.815),(sig*.2,-.035,.74),(sig*.196,-.037,.65),(sig*.18,-.036,.586)],M,th,.009)
 ell("Knee flex seal",(sig*.125,.006,.50),(.155,.161,.151),W,kn,24,14)
 sculpt_panel("Knee impact shield",[(.451,.065,.084,sig*.125,.008),(.474,.084,.103,sig*.125,.012),(.512,.098,.117,sig*.125,.014),(.548,.087,.096,sig*.125,.010),(.566,.071,.083,sig*.125,.006)],14,166,M,kn,28,.014,.02,.006)
 # Calf taper into ankle and substantial shin armor, rear side contact-safe.
 shell("Sculpted lower leg liner",[(.126,.057,.065,sig*.133,-.006),(.17,.069,.082,sig*.133,-.012),(.23,.082,.099,sig*.132,-.012),(.32,.096,.105,sig*.13,-.015),(.394,.091,.094,sig*.127,-.01),(.46,.08,.084,sig*.125,.002),(.508,.065,.065,sig*.125,.005)],T,kn,36,.84)
 sculpt_panel("Shin pressure shield",[(.158,.064,.078,sig*.133,-.006),(.198,.079,.094,sig*.133,-.012),(.254,.092,.108,sig*.132,-.012),(.338,.101,.112,sig*.129,-.01),(.407,.094,.103,sig*.127,-.005),(.461,.079,.084,sig*.125,0)],11,162,U,kn,32,.015,.015,.004)
 sculpt_panel("Rear calf sculpted shell",[(.19,.073,.093,sig*.133,-.008),(.25,.091,.107,sig*.131,-.012),(.325,.103,.113,sig*.129,-.014),(.392,.097,.104,sig*.127,-.01),(.437,.084,.089,sig*.125,-.004)],215,327,C,kn,28,.012,.024)
 line("Raised tibial contour",[(sig*.133,.078,.177),(sig*.132,.094,.25),(sig*.13,.108,.33),(sig*.125,.083,.444)],C,kn,.008)
 for z in (.266,.289,.313):line("Shin machined inset",[(sig*.111,.092,z),(sig*.15,.097,z+.003)],M,kn,.0035)
 # Real foot contact silhouette preserved (sole starts at 4mm).
 shell("Insulated tread outsole",[(.004,.078,.133,sig*.134,.037),(.020,.088,.142,sig*.134,.037),(.041,.088,.142,sig*.134,.037),(.051,.083,.136,sig*.134,.037)],W,ft,36,.74)
 shell("Continuous armored boot",[(.045,.084,.139,sig*.134,.037),(.07,.084,.14,sig*.134,.037),(.094,.081,.13,sig*.134,.027),(.131,.072,.096,sig*.133,.005),(.16,.064,.077,sig*.133,-.006),(.181,.059,.065,sig*.133,-.009)],M,ft,36,.79)
 sculpt_panel("Curved ceramic toe shield",[(.051,.084,.142,sig*.134,.037),(.073,.087,.143,sig*.134,.037),(.097,.082,.133,sig*.134,.027),(.116,.075,.112,sig*.134,.014)],14,166,C,ft,30,.01,.016)
 for z in (.14,.158):tor("Ankle flexible gasket",(sig*.133,-.006,z),.061,.006,W,ft,axis="Z",seg=22,small=5)
 for y in (-.041,.028,.098):box("Boot side tread inset",(sig*.201,y,.028),(.021,.047,.026),M,ft,.004)
# Restore the exact original node ordering: script creates torso then head,
# but node names/parents/transforms/animation tracks are the actual contract.
print("FIT_METRICS",fit_metrics,flush=True)
A.export_current("hero","hero")

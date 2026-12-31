"""Saqr V86 independent silhouette exploration. The previous V85 body is
the editable donor; rebuild the helmet and shoulder/torso silhouette rather
than adding more primitive ornaments. Runtime untouched. Author in metric."""
import sys,os
from pathlib import Path
here=Path(__file__).resolve().parent
if not os.environ.get("SCRAP_CHARACTER_OUT"):raise SystemExit("SCRAP_CHARACTER_OUT must be isolated")
source=(here/"build_saqr_v85_exoshell.py").read_text()
a=source.index('# Helmet inspired by rescue/')
b=source.index('# Sculpted back-pack forms',a)
helmet='''# Original Falcon salvage automaton: broad swept protective monocoque,
# blade-like optical recess, short lower chin and close fitted cervical yoke.
# All geometry is original, no third-party design.
shell("V86 composite monocoque helmet",[
 (1.508,.084,.086,0,.004),(1.537,.106,.111,0,.011),
 (1.581,.134,.139,0,.014),(1.626,.145,.151,0,.005),
 (1.674,.151,.144,0,-.010),(1.716,.144,.128,0,-.025),
 (1.755,.119,.102,0,-.039),(1.781,.079,.075,0,-.047),
 (1.799,.028,.034,0,-.052)],C,head,64,.74)
# Closed full-width dark front aperture sculpted as a broad plane, tapered
# toward cheek and not a protruding round bubble visor.
def cranial_face(n,outline,mat,bulge=.004,th=.009):
 P=[]
 for x,z in outline:
  ray=Vector((x,.45,z));hit=None
  for bv in BASE[head.name]:
   p=bv.ray_cast(ray,Vector((0,-1,0)),.65)[0]
   if p is not None and (hit is None or p.y>hit.y):hit=p
  P.append((x,(hit.y if hit is not None else .115)+.005,z))
 return dorsal_plate(n,P,mat,head,bulge,th)
cranial_face("V86 continuous graphite facial aperture",[
 (-.122,1.701),(-.087,1.719),(-.035,1.706),(0,1.696),
 (.035,1.706),(.087,1.719),(.122,1.701),(.132,1.646),
 (.107,1.594),(.063,1.548),(0,1.523),(-.063,1.548),
 (-.107,1.594),(-.132,1.646)],M,.014,.014)
# True faceted optical inserts split by central ceramic-keel silhouette.
for side in (-1,1):
 # Surface-aware sloped long optical aperture, full geometry.
 ar=[(side*x,z)for x,z in [( .015,1.669),(.052,1.690),(.112,1.698),(.126,1.682),(.106,1.649),(.061,1.638),(.016,1.65)]]
 if side<0:ar.reverse()
 cranial_face("V86 smoked faceted optic",ar,"Dark glass",.017,.006)
 # brow and jaw independently machined into the outer form.
 ar=[(side*x,z)for x,z in [(.016,1.707),(.072,1.735),(.135,1.722),(.145,1.701),(.105,1.699),(.049,1.682),(.017,1.678)]]
 if side<0:ar.reverse()
 cranial_face("V86 swept brow armor",ar,C,.017,.009)
 ar=[(side*x,z)for x,z in [(.056,1.632),(.118,1.654),(.130,1.618),(.093,1.568),(.041,1.538),(.026,1.555),(.060,1.589)]]
 if side<0:ar.reverse()
 cranial_face("V86 sculpted cheek mandible",ar,U,.018,.010)
 pts=[]
 for x,z in [(side*.021,1.676),(side*.054,1.687),(side*.083,1.693),(side*.111,1.691)]:
  h0=max((bv.ray_cast(Vector((x,.45,z)),Vector((0,-1,0)),.65)[0].y for bv in BASE[head.name] if bv.ray_cast(Vector((x,.45,z)),Vector((0,-1,0)),.65)[0] is not None),default=.125)
  pts.append((x,h0+.034,z))
 line("V86 narrow amber optic",pts,E,head,.0031)
 # Side shoulder-like helmet contours, restrained functional seam.
 sculpt_panel("V86 temple graphite inset",[(1.57,.116,.115,0,.012),(1.609,.145,.142,0,.008),(1.663,.151,.147,0,-.012),(1.712,.143,.135,0,-.025),(1.747,.115,.103,0,-.038)],-36 if side>0 else 144,22 if side>0 else 202,M,head,32,.009,.014,.003)
cranial_face("V86 central ceramic keel",[(-.020,1.704),(.020,1.704),(.035,1.648),(.024,1.595),(0,1.567),(-.024,1.595),(-.035,1.648)],C,.019,.01)
cranial_face("V86 titanium jaw closure",[(-.064,1.554),(.064,1.554),(.047,1.52),(0,1.51),(-.047,1.52)],U,.009,.01)
# Cervical linkage contained by an integrated shoulder yoke, not a long
# unsupported cone. Retain exact head pivot and old movement contract.
shell("V86 cervical joint liner",[(1.408,.084,.089,0,.0),(1.45,.091,.093,0,0),(1.49,.097,.097,0,0),(1.515,.083,.084,0,0),(1.545,.072,.073,0,0)],W,torso,44,.86)
sculpt_panel("V86 broad contiguous armored shoulder yoke",[(1.372,.204,.123,0,0),(1.41,.180,.123,0,0),(1.448,.139,.109,0,0),(1.475,.118,.103,0,-.002),(1.493,.102,.096,0,-.003)],5,175,C,torso,50,.012,.025,.005)
sculpt_panel("V86 rear collar housing",[(1.385,.179,.135,0,-.006),(1.423,.155,.119,0,-.007),(1.46,.124,.105,0,-.006),(1.489,.104,.095,0,-.003)],185,355,U,torso,46,.012,.015,.002)
'''
source=source[:a]+helmet+source[b:]
# Replace the busy V85 chest design, not just its material. One fitted
# panel per side, no extra lower overlapping shell or floating nicks.
c0=source.index('# Integrated layered chest:')
c1=source.index('# Lower abdomen overlapping compression',c0)
body='''# V86B strong structural chest: two large tapered ceramic shells with
# a clean central keyway and recessed core. Deliberately keep panel seams
# separate, no floating micro pieces. Outline visually readable at TPP distance.
for side in (-1,1):
 ar=(12,78) if side>0 else (102,168)
 p=[(1.119,.192,.162,0,0),(1.16,.214,.177,0,0),(1.22,.239,.190,0,0),
 (1.285,.249,.191,0,0),(1.347,.245,.174,0,0),(1.399,.213,.14,0,0),
 (1.421,.161,.119,0,0)]
 sculpt_panel("V86B large contoured rescue chest",p,*ar,C,torso,42,.015,.025,.006)
 # one sculpted seam in relief following the contour, instead of random greebles
 line("V86B chest shoulder seam",[(side*.075,.176,1.382),(side*.135,.173,1.385),(side*.193,.149,1.353)],U,torso,.004)
 # Preserve center status strip visual role and use separate vertical small plate.
dorsal_plate("V86B sternum recessed graphite keyway",[
 (-.042,.193,1.121),(.042,.193,1.121),(.055,.199,1.23),(.046,.197,1.36),
 (.025,.149,1.403),(-.025,.149,1.403),(-.046,.197,1.36),(-.055,.199,1.23)],M,torso,.007,.010)
dorsal_plate("V86B sternum amber status mount",[(-.024,.206,1.196),(.024,.206,1.196),(.028,.212,1.306),
 (0,.204,1.338),(-.028,.212,1.306)],B,torso,.004,.004)
for x in (-.009,.009):line("V86B subdued amber status slit",[(x,.223,1.233),(x,.223,1.291)],E,torso,.003)
'''
source=source[:c0]+body+source[c1:]
# Pelvic plates terminate below the belt so they do not z-fight through it.
source=source.replace('(.891,.208,.153,0,0),(.935,.194,.141,0,0)','(.867,.201,.145,0,0),(.879,.192,.141,0,0)')
# Lower limb silhouette retains contact height and exact pivots; toe/heel have
# a clear forward industrial wedge instead of one round primitive.
source=source.replace('(.020,.088,.142,sig*.134,.037),(.041,.088,.142,sig*.134,.037)', '(.020,.092,.164,sig*.134,.054),(.041,.092,.164,sig*.134,.054)')
source=source.replace('(.045,.084,.139,sig*.134,.037),(.07,.084,.14,sig*.134,.037),(.094,.081,.13,sig*.134,.027)', '(.045,.088,.162,sig*.134,.054),(.07,.088,.156,sig*.134,.05),(.094,.083,.135,sig*.134,.032)')
source=source.replace('(.051,.084,.142,sig*.134,.037),(.073,.087,.143,sig*.134,.037),(.097,.085,.133,sig*.134,.027)', '(.051,.093,.164,sig*.134,.054),(.073,.091,.158,sig*.134,.05),(.097,.085,.138,sig*.134,.032)')
# Keep names of rig and all established pivots; replace visual shell shape.
# Substantial overall silhouette changes: upper shoulders broad while
# torso lower abdomen slightly thick and forearm bulk continuous.
source=source.replace('(1.375,.129,.130,sig*.282,0)', '(1.375,.151,.139,sig*.292,0)')
source=source.replace('(1.415,.117,.121,sig*.269,0)', '(1.415,.139,.137,sig*.282,0)')
source=source.replace('(1.338,.111,.123,sig*.284,0)', '(1.338,.128,.132,sig*.290,0)')
source=source.replace('(1.461,.070,.082,sig*.254,0)', '(1.461,.085,.094,sig*.262,0)')
source=source.replace('(1.235,.218,.153)', '(1.235,.228,.159)').replace('(1.32,.222,.145)', '(1.32,.234,.152)')
source=source.replace('(1.23,.224,.18,0,0)', '(1.23,.240,.184,0,0)').replace('(1.29,.232,.180,0,0)', '(1.29,.250,.189,0,0)')
# Preserve vertical dimension, stronger forearm silhouette.
source=source.replace('(1.08,.098,.108,sig*.321,.007)', '(1.08,.105,.116,sig*.321,.007)')
source=source.replace('(1.035,.095,.106,sig*.326,.009)', '(1.035,.103,.116,sig*.326,.009)')
# Fix source context for author file paths while retaining isolated output.
exec(compile(source,str(here/'build_saqr_v85_exoshell.py'),'exec'),{'__file__':str(here/'build_saqr_v85_exoshell.py'),'__name__':'__main__'})

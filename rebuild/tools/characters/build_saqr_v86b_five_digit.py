"""Original right-hand rebuild. Four fingers plus opposable thumb; three
articulated phalanges per finger. Same five clip names and forearm interface,
distinct isolated candidate. Data driven from established Saqr axis convention."""
import os
from pathlib import Path
here=Path(__file__).resolve().parent
if not os.environ.get("SCRAP_GAUNTLET_OUT"):raise SystemExit("isolated output required")
source=(here/"build_hero_gauntlet.py").read_text()
a=source.index('for ki,x in enumerate((-.052,0,.052)):')
b=source.index('# Thumb on medial',a)
digits='''# The old asset had three fingers + a thumb. Four anatomically spaced
# fingers have independent base, intermediate and distal nodes; no duplicate
# finger mesh and no shared animation channel.
for ki,(x,y,L1,L2,L3,R) in enumerate([
 (-.060,.536,.060,.036,.027,.0174),(-.020,.546,.067,.040,.029,.0183),
 (.021,.541,.064,.038,.028,.0179),(.061,.527,.052,.030,.024,.0153)]):
 z=-.007;f=A.jt("Finger.%d.Base"%(ki+1),(x,y,z),palm)
 p1=(x,y+L1,z-.011);tip=A.jt("Finger.%d.Tip"%(ki+1),p1,f)
 p2=(x,y+L1+L2,z-.026);dist=A.jt("Finger.%d.Distal"%(ki+1),p2,tip)
 ell("Finger MCP bearing",(x,y+.006,z), (2*R,2*R,.035), "Satin gunmetal",f,24,12)
 long_shell("Continuous proximal glove phalanx",[
 (y+.002,R*.91,R*.93,x,z),(y+.017,R*1.02,R*.99,x,z-.003),
 (y+L1*.62,R*.94,R*.96,x,z-.007),(y+L1*.96,R*.79,R*.85,x,z-.011)],"Undersuit ▪ carbon weave",f,24,.82,.002)
 dorsal_plate("Sculpted proximal ceramic shield",
 [(x-R*.78,y+.011,z+R*.92),(x+R*.78,y+.011,z+R*.92),
 (x+R*.71,y+L1*.75,z+R*.87-.008),(x-R*.71,y+L1*.82,z+R*.83-.010)],"Glazed ceramic bone",f,.006,.002)
 ell("Finger PIP joint",p1,(R*1.65,R*1.63,R*1.72),"Oxidized bronze",tip,20,10)
 long_shell("Continuous intermediary phalanx",[
 (p1[1],R*.79,R*.77,x,p1[2]),(p1[1]+L2*.37,R*.83,R*.82,x,p1[2]-.006),
 (p2[1],R*.70,R*.71,x,p2[2])],"Milled graphite",tip,24,.83,.002)
 dorsal_plate("Machined intermediary finger scale",[(x-R*.64,p1[1]+.004,p1[2]+R*.83),(x+R*.64,p1[1]+.004,p1[2]+R*.83),
 (x+R*.58,p2[1]-.005,p2[2]+R*.70),(x-R*.58,p2[1]-.005,p2[2]+R*.70)],"Saqr camera teal titanium",tip,.006,.002)
 ell("Finger DIP joint",p2,(R*1.43,R*1.45,R*1.47),"Satin gunmetal",dist,20,10)
 long_shell("Curved soft fingertip",[(p2[1],R*.69,R*.65,x,p2[2]),
 (p2[1]+L3*.54,R*.74,R*.70,x,p2[2]-.008),
 (p2[1]+L3*.88,R*.55,R*.55,x,p2[2]-.013),
 (p2[1]+L3,R*.25,R*.30,x,p2[2]-.015)],"Undersuit ▪ carbon weave",dist,24,.90,.002)
 dorsal_plate("Distal dorsal ceramic nail",[(x-R*.52,p2[1]+.004,p2[2]+R*.68),(x+R*.52,p2[1]+.004,p2[2]+R*.68),
 (x+R*.37,p2[1]+L3*.75,p2[2]-.008+R*.58),(x-R*.37,p2[1]+L3*.75,p2[2]-.008+R*.58)],"Glazed ceramic bone",dist,.005,.002)
'''
source=source[:a]+digits+source[b:]
# The grip flexion is distributed among all three joints rather than bone
# rotation 1:1; individual finger spreading centered between middle and ring.
source=source.replace('r[0]=-.52*q if key.endswith("Base") else -.60*q','r[0]=-.42*q if key.endswith("Base") else -.49*q if key.endswith("Tip") else -.28*q')
source=source.replace('r[0]=.25*q if key.endswith("Base") else .36*q','r[0]=.20*q if key.endswith("Base") else .23*q if key.endswith("Tip") else .15*q')
source=source.replace('(i-2)*.15*q','(i-2.5)*.065*q')
source=source.replace('r[0]=.32*q if key.endswith("Base") else .17*q','r[0]=.24*q if key.endswith("Base") else .13*q if key.endswith("Tip") else .08*q')
source=source.replace('r[0]=-.27*q if key.endswith("Base") else -.40*q','r[0]=-.22*q if key.endswith("Base") else -.28*q if key.endswith("Tip") else -.19*q')
# Smooth manufactured forearm sectors using real denser arc sampling.
# Preserve their metric outline and exact connection-interface positions.
source=source.replace('return mesh(name,vs,fs,mat,j,False,bevel)', 'return mesh(name,vs,fs,mat,j,True,bevel)')
source=source.replace('ROOT,.018,7,.006','ROOT,.018,36,.004')
source=source.replace('ROOT,.015,6,.005','ROOT,.015,32,.004')
source=source.replace('ROOT,.013,5,.004','ROOT,.013,24,.003')
source=source.replace('ROOT,.021,24,.004','ROOT,.021,56,.004')
source=source.replace('ROOT,20,.72)','ROOT,48,.78,.003)')
source=source.replace('palm,16,.65,.004)','palm,40,.80,.003)')
exec(compile(source,str(here/'build_hero_gauntlet.py'),'exec'),{'__file__':str(here/'build_hero_gauntlet.py'),'__name__':'__main__'})

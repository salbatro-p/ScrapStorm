"""The Palimpsest, an original archive-repair sentinel. A rigid articulated
hard-surface actor, layered ceramic plates, no copied character assets."""
import os,sys
from pathlib import Path
from math import pi,sin,cos
sys.path.insert(0,str(Path(__file__).parent));os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A
A.paint("Palimpsest dark basalt","26363F",.22,.67,grain=True)
A.paint("Palimpsest archive porcelain","B9C2B7",.21,.43,grain=True)
A.paint("Palimpsest copper laminate","9B6A48",.75,.39,grain=True)
A.paint("Palimpsest cyan trace","75E6C0",.0,.28,1.45)
A.paint("Palimpsest recessed glass","15212B",.32,.42,grain=True)
A.paint("Palimpsest caution amber","F5AD62",.0,.32,1.30)
A.start("palimpsest")
torso=A.jt("Torso",(0,0,1.63))
head=A.jt("Head",(0,0,2.88),torso)
# Tall inverted tapered shell; an archive stack rather than a furnace.
A.shell("Tapered central template core",[(1.20,.26,.23),(1.45,.39,.34),(1.85,.48,.38),(2.38,.63,.39),(2.73,.32,.28)],"Palimpsest dark basalt",torso,12,.76,True,.014)
for j in range(5):
    z=1.52+j*.18;w=.38+j*.061
    A.profile("Separated archive lamella", [(-w,z-.09),(-w*.76,z+.09),(w*.76,z+.09),(w,z-.09),(w*.72,z-.15),(-w*.72,z-.15)],.30+j*.018,.36+j*.018,"Palimpsest archive porcelain" if j%2==0 else "Palimpsest copper laminate",torso,.013)
    A.box("Cyan template edge",(0,.408+j*.016,z-.045),(w*1.44,.028,.041),"Palimpsest cyan trace",torso,.005)
A.plate("Vertical unnumbered core",0,.48,2.42,.125,.22,.054,"Palimpsest recessed glass",torso,shape=[(-.7,-1),(.7,-1),(1,-.22),(.65,1),(-.65,1),(-1,-.22)],w=.012)
A.plate("Internal index aperture",0,.529,2.42,.055,.16,.023,"Palimpsest cyan trace",torso,shape=[(-.65,-1),(.65,-1),(1,-.22),(.5,1),(-.5,1),(-1,-.22)],w=.006)
for side in [-1,1]:
    # Curved outboard archive rack shoulder fins; silhouette distinct.
    A.profile("Tiered shoulder archive rail",[(side*.32,2.66),(side*.73,2.80),(side*.91,2.57),(side*.77,2.14),(side*.48,2.23)],-.10,.20,"Palimpsest copper laminate",torso,.019)
    A.tube("External carrier conduit",[(side*.38,-.22,1.40),(side*.60,-.21,1.86),(side*.60,-.20,2.43),(side*.42,-.15,2.61)],.052,"Palimpsest archive porcelain",torso,10)
# Three narrow independent optical slits on one low shielded head.
A.shell("Flat trifold optical casing",[(2.69,.18,.21),(2.83,.31,.30),(3.10,.36,.26),(3.20,.24,.18),(3.24,.12,.12)],"Palimpsest archive porcelain",head,12,.68,False,.011)
A.plate("Black triangular face board",0,.315,2.97,.29,.17,.058,"Palimpsest recessed glass",head,shape=[(-1,-.27),(-.65,-.90),(.65,-.90),(1,-.27),(.62,1),(-.62,1)],w=.011)
for side in [-1,0,1]:
    A.box("Separated cyan optic",(side*.135,.374,3.00),(.072,.035,.15),"Palimpsest cyan trace",head,.006,rot=(0,side*.12,0))
for side in [-1,1]:
    A.profile("Rear recorder blade",[(side*.15,3.17),(side*.28,3.46),(side*.38,3.39),(side*.35,3.06)],-.17,-.09,"Palimpsest copper laminate",head,.009)
    A.tube("Blade energy seam",[(side*.21,-.083,3.15),(side*.29,-.083,3.35),(side*.34,-.083,3.33)],.014,"Palimpsest caution amber",head,8)
# Slender limbs with layered folding blade plates, distinct from Gyre pistons.
for side in [-1,1]:
    tag="L" if side==-1 else "R"
    sh=(side*.73,0,2.34);el=(side*.95,.04,1.69);wr=(side*1.04,.19,1.08)
    arm=A.jt("Arm."+tag,sh,torso);fore=A.jt("Forearm."+tag,el,arm)
    A.ell("Archive hinge shoulder",sh,(.25,.25,.27),"Palimpsest dark basalt",arm,seg=14,rings=8)
    A.cylinder("Twin upper link",sh,el,.13,"Palimpsest copper laminate",arm,r2=.10,v=10)
    A.profile("Upper laminate shield",[(side*.64,2.28),(side*.84,2.32),(side*1.08,1.77),(side*.88,1.70)],.12,.24,"Palimpsest archive porcelain",arm,.014)
    A.ell("Forearm pivot",el,(.21,.23,.22),"Palimpsest copper laminate",fore,seg=12,rings=7)
    A.cylinder("Forearm link",el,wr,.16,"Palimpsest dark basalt",fore,v=10)
    for j in range(3):
        z=1.18+j*.16
        A.plate("Folded indexed forearm lamella",side*1.04,.27,z,.20,.105,.062,"Palimpsest archive porcelain",fore,shape=[(-.7,-1),(.72,-1),(1,-.2),(.65,1),(-.65,1),(-1,-.2)],w=.012)
        A.box("Forearm visible index",(side*1.04,.344,z),(.14,.022,.023),"Palimpsest caution amber",fore,.003)
    A.box("Template grasp",wr,(.32,.31,.25),"Palimpsest dark basalt",fore,.018)
    for j in range(3):A.box("Closed segmented finger",(wr[0]+(j-1)*.10,wr[1]+.13,wr[2]-.13),(.075,.085,.195),"Palimpsest archive porcelain",fore,.007)
    hip=(side*.30,0,1.30);knee=(side*.37,.055,.67);foot=(side*.40,.10,.13)
    leg=A.jt("Leg."+tag,hip,torso);shin=A.jt("Shin."+tag,knee,leg);ft=A.jt("Foot."+tag,foot,shin)
    A.cylinder("Femur graphite strut",hip,knee,.13,"Palimpsest dark basalt",leg,v=12)
    A.profile("Upper leg repair panel",[(side*.18,1.21),(side*.37,1.26),(side*.50,.78),(side*.31,.76)],.10,.23,"Palimpsest copper laminate",leg,.012)
    A.ell("Indexed knee hinge",knee,(.22,.23,.20),"Palimpsest copper laminate",shin,seg=12,rings=7)
    A.cylinder("Lower precision strut",knee,foot,.12,"Palimpsest dark basalt",shin,v=10)
    A.profile("Tibial porcelain laminate",[(side*.24,.62),(side*.48,.61),(side*.53,.20),(side*.29,.19)],.09,.21,"Palimpsest archive porcelain",shin,.013)
    A.box("Wide stabilizing shoe",(foot[0],foot[1],.123),(.45,.54,.238),"Palimpsest dark basalt",ft,.022)
    A.box("Shoe front lip",(foot[0],foot[1]+.178,.228),(.40,.20,.073),"Palimpsest copper laminate",ft,.008)
A.export_current("palimpsest","palimpsest")

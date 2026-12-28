"""Original Gyre Keeper — an industrial counterweight guardian.
Rigid articulated hard-surface geometry, two asymmetric piston forearms,
olive-black ceramic, oxidized brass, independent native action clips.
"""
import os,sys
from pathlib import Path
from math import pi,sin,cos
sys.path.insert(0,str(Path(__file__).parent))
os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A
A.paint("Gyre black ceramic","383130",.27,.67,grain=True)
A.paint("Gyre steel face","747166",.52,.53,grain=True)
A.paint("Gyre bronze shoulder","ad7949",.72,.48,grain=True)
A.paint("Gyre carbon recess","211f23",.13,.79,grain=True)
A.paint("Gyre amber status","ffbb58",.0,.29,1.35)
A.paint("Gyre pale marker","d9c6a0",.15,.58,grain=True)
A.start("gyrekeeper")
torso=A.jt("Torso",(0,0,1.69))
head=A.jt("Head",(0,.03,2.88),torso)
# Broad tapered power mantle, staggered ceramic plates and recessed furnace.
A.shell("Conservation chassis",[(1.05,.32,.33),(1.24,.50,.44),(1.58,.69,.46),(2.17,.86,.51),(2.55,.67,.41),(2.75,.41,.31)],"Gyre black ceramic",torso,12,.70,True,.019)
A.box("Recessed heat chamber",(0,.47,1.98),(1.02,.21,.78),"Gyre carbon recess",torso,.04)
for y in range(5):
    z=1.70+y*.145
    A.box("Furnace cooling louvers",(0,.61,z),(.81,.075,.072),"Gyre bronze shoulder",torso,.012)
    A.box("Louver light seam",(0,.66,z+.025),(.64,.025,.023),"Gyre amber status",torso,.003)
for side in [-1,1]:
    A.profile("Angled shoulder carapace",[(side*.36,2.59),(side*.74,2.58),(side*1.01,2.36),(side*.89,1.90),(side*.54,2.04)],.06,.26,"Gyre steel face",torso,.023)
    A.cylinder("Core load feed",(side*.50,-.23,1.54),(side*.60,-.23,2.36),.073,"Gyre bronze shoulder",torso,v=10)
A.box("Rear heat exchanger",(0,-.42,2.13),(.85,.34,.83),"Gyre carbon recess",torso,.035)
for z in (1.86,2.03,2.2,2.37):
    A.box("Rear diagonal fins",(0,-.61,z),(.79,.08,.07),"Gyre steel face",torso,.008)
# A helmet without a humanoid face: low offset slit and heavy vertical keel.
A.shell("Armored actuator head",[(2.62,.24,.25),(2.71,.42,.30),(2.96,.47,.32),(3.16,.31,.24),(3.24,.20,.17)],"Gyre steel face",head,10,.77,True,.012)
A.box("Optical slit recess",(0,.33,2.94),(.71,.13,.17),"Gyre carbon recess",head,.012)
for side in (-1,1):
    A.box("Split amber slit",(side*.19,.407,2.94),(.28,.037,.052),"Gyre amber status",head,.004)
A.box("Counterweight crown",(0,-.055,3.22),(.21,.31,.25),"Gyre bronze shoulder",head,.022)
# Wide articulated piston assemblies; the left carries a protective slider
# plate while right carries an asymmetric exposed bearing.
for side in [-1,1]:
    tag="R" if side==1 else "L"
    shoulder=(side*.82,0,2.30);elbow=(side*1.12,.08,1.68);wrist=(side*1.34,.12,1.03)
    arm=A.jt("Arm."+tag,shoulder,torso);fore=A.jt("Forearm."+tag,elbow,arm)
    A.ell("Shoulder ball joint",shoulder,(.33,.31,.32),"Gyre carbon recess",arm,seg=16,rings=8)
    A.cylinder("Upper heavy actuator",shoulder,elbow,.19,"Gyre bronze shoulder",arm,r2=.15,v=10)
    A.cylinder("Offset polished piston",(shoulder[0]-.12*side,.29,shoulder[2]),(elbow[0]-.13*side,.32,elbow[2]),.069,"Gyre steel face",arm,v=8)
    A.ell("Elbow bearing",elbow,(.27,.30,.27),"Gyre steel face",fore,seg=12,rings=7)
    A.cylinder("Counterweight forearm",elbow,wrist,.25 if side==1 else .30,"Gyre black ceramic",fore,r2=.23,v=10)
    for z in (1.28,1.48):
        A.box("Indexed arm plate",(side*1.29,.37,z),(.30,.075,.20),"Gyre bronze shoulder",fore,.013)
    A.box("Amber pressure indicator",(side*1.27,.415,1.48),(.18,.027,.09),"Gyre amber status",fore,.004)
    A.box("Segmented gripper block",(wrist[0],wrist[1],wrist[2]-.105),(.42,.36,.31),"Gyre carbon recess",fore,.021)
    for k in range(3):
        A.box("Knuckle ceramic tooth",(wrist[0]+(k-1)*.12,wrist[1]+.16,wrist[2]-.105),(.09,.1,.22),"Gyre steel face",fore,.008)
    hip=(side*.36,0,1.14);knee=(side*.43,.05,.61);foot=(side*.47,.16,.13)
    leg=A.jt("Leg."+tag,hip,torso);shin=A.jt("Shin."+tag,knee,leg);ft=A.jt("Foot."+tag,foot,shin)
    A.ell("Load hip",hip,(.29,.30,.27),"Gyre bronze shoulder",leg,seg=12,rings=7)
    A.cylinder("Femur load strut",hip,knee,.15,"Gyre black ceramic",leg,v=10)
    A.box("Angular knee plate",(knee[0],.21,knee[2]),(.39,.23,.37),"Gyre steel face",shin,.022)
    A.cylinder("Hydraulic tibia",knee,foot,.145,"Gyre bronze shoulder",shin,r2=.124,v=10)
    A.box("Wide load foot",(foot[0],foot[1],.125),(.55,.66,.24),"Gyre carbon recess",ft,.025)
    A.box("Foot toe flange",(foot[0],foot[1]+.20,.23),(.47,.26,.085),"Gyre steel face",ft,.009)
    for j in range(3):
        A.box("Foot grip ridge",(foot[0],foot[1]-.19+j*.18,.037),(.44,.07,.035),"Gyre black ceramic",ft,.004)
A.export_current("gyrekeeper","gyrekeeper")

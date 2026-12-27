"""Original six-legged marine maintenance guardian for Folded Harbor."""
import os,sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A
from math import pi,sin,cos
A.paint("Tide oxidized shell","47635c",.34,.62,grain=True)
A.paint("Tide deep casing","253c43",.49,.52,grain=True)
A.paint("Tide porcelain strakes","9fae9a",.2,.55,grain=True)
A.paint("Tide copper fastener","98744f",.75,.40,grain=True)
A.paint("Tide signal optical","a3eed1",.0,.35,1.25)
A.start("tidewarden")
torso=A.jt("Torso",(0,0,1.18))
head=A.jt("Head",(0,.83,1.28),torso)
# Long six-sided underwater nacelle, layered shell and unmistakable rear turbine.
A.shell("Pressure casing",[(.65,.74,.87),(.83,1.0,1.08),(1.28,1.08,1.10),(1.70,.85,.89),(1.92,.43,.56)],"Tide deep casing",torso,18,.57,True,.025)
for side in [-1,1]:
    A.shell("Curved armored shoulder",[(.92,.20,.78,side*.88,-.02),(1.18,.29,.92,side*.85,-.02),(1.53,.27,.78,side*.77,-.03),(1.77,.16,.55,side*.62,-.02)],"Tide oxidized shell",torso,12,.63,True,.018)
    for i in range(3):
        yy=-.68+i*.52
        A.box("Overlapping shell fin",(side*(.77-.065*i),yy,1.66),(.28,.44,.22),"Tide porcelain strakes",torso,.025,rot=(0,side*.35,side*.08))
        A.cylinder("Shell seal bolt",(side*.89,yy,1.36),(side*.98,yy,1.36),.058,"Tide copper fastener",torso,v=8)
    for i in range(4):
        yy=-.67+i*.40
        A.box("Side luminous inspection slit",(side*.98,yy,1.02),(.055,.23,.06),"Tide signal optical",torso,.008)
# segmented dorsal plating, pressure gauge and plume vanes
for i in range(4):
    yy=-.77+i*.47
    A.shell("Dorsal ceramic strake",[(1.65,.46,.18,0,yy),(1.79,.48,.18,0,yy),(1.94,.30,.15,0,yy)],"Tide porcelain strakes",torso,10,.61,True,.013)
A.cylinder("Rear turbine housing",(0,-.86,1.21),(0,-1.34,1.21),.54,"Tide deep casing",torso,v=20)
A.torus("Turbine copper lip",(0,-1.37,1.21),.46,.055,"Tide copper fastener",torso,axis='Y',seg=22,small=6)
A.cylinder("Turbine central hub",(0,-1.36,1.21),(0,-1.43,1.21),.14,"Tide signal optical",torso,v=12)
for k in range(7):
    a=k*2*pi/7
    A.box("Turbine vane",(.28*cos(a),-1.4,1.21+.28*sin(a)),(.33,.06,.09),"Tide porcelain strakes",torso,.01,rot=(0,-a-.35,0))
# Wide optical head instead of a face.
A.shell("Survey sensor wedge",[(.98,.42,.36,0,.97),(1.21,.57,.48,0,1.03),(1.47,.48,.34,0,1.14),(1.58,.26,.19,0,1.08)],"Tide oxidized shell",head,12,.55,True,.017)
for side in [-1,1]:
    A.cylinder("Optical recess",(side*.30,1.29,1.25),(side*.30,1.48,1.25),.18,"Tide deep casing",head,v=14)
    A.torus("Sensor bezel",(side*.30,1.50,1.25),.144,.025,"Tide copper fastener",head,axis='Y',seg=16,small=6)
    A.ell("Emerald optical lens",(side*.30,1.52,1.25),(.24,.08,.24),"Tide signal optical",head,seg=12,rings=6)
A.plate("Central directional sensor",0,1.45,1.35,.095,.15,.12,"Tide porcelain strakes",head,w=.012)
# Six load-bearing articulated legs. Each side alternates gait phases.
for side in [-1,1]:
    label="R" if side==1 else "L"
    for i,yy in enumerate([-.63,.00,.63]):
        prefix=str(i)+'.'+label
        hip=(side*.82,yy,.88)
        knee=(side*1.30,yy+.10,.56)
        foot=(side*1.33,yy+.22,.10)
        upper=A.jt("Leg."+prefix,hip)
        lower=A.jt("Shin."+prefix,knee,upper)
        A.ell("Hip bearing",hip,(.37,.35,.36),"Tide copper fastener",upper,seg=12,rings=6)
        A.cylinder("Hydraulic thigh",hip,knee,.16,"Tide deep casing",upper,r2=.128,v=12)
        A.ell("Guard plate",((hip[0]+knee[0])*.5,yy,.78),(.49,.28,.26),"Tide oxidized shell",upper,seg=12,rings=6,rot=(0,side*.47,0))
        A.ell("Knee pivot",knee,(.28,.28,.27),"Tide copper fastener",lower,seg=12,rings=6)
        A.cylinder("Hydraulic shank",knee,foot,.12,"Tide porcelain strakes",lower,r2=.076,v=10)
        A.box("Rubberized foot",foot,(.30,.39,.17),"Tide deep casing",lower,.027)
    arm=A.jt("Arm."+label,(side*.71,.76,1.02),torso)
    fore=A.jt("Forearm."+label,(side*.91,1.18,.95),arm)
    A.cylinder("Manipulator arm",(side*.71,.76,1.02),(side*.91,1.18,.95),.16,"Tide deep casing",arm,v=10)
    A.ell("Manipulator housing",(side*.94,1.30,.90),(.40,.45,.31),"Tide oxidized shell",fore,seg=12,rings=7)
    for sign in [-1,1]:
        pts=[(side*.94+sign*.09,1.37,.91),(side*.94+sign*.18,1.61,.88),(side*.94+sign*.095,1.84,.90)]
        A.tube("Curved manipulator prong",pts,.067,"Tide porcelain strakes",fore,8)
        A.cylinder("Claw luminous edge",pts[1],pts[2],.024,"Tide signal optical",fore,v=6,bevelw=0)
A.export_current("tidewarden","tidewarden")

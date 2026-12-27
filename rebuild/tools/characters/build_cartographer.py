"""Cartographer: original mechanical optical map instrument, three-foot tripod.
All hard surface geometry, materials and animations authored here. The model
is separate from the agent's physics capsule; no baked root locomotion.
"""
import os,sys
from pathlib import Path
from math import pi,sin,cos
sys.path.insert(0,str(Path(__file__).parent))
os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A

A.paint("Cartographer enamel","d5c9ab",.23,.52,grain=True)
A.paint("Cartographer ceramic dusk","414958",.35,.55,grain=True)
A.paint("Cartographer patinated brass","927b55",.78,.45,grain=True)
A.paint("Cartographer void lens","24293d",.52,.31,grain=True)
A.paint("Cartographer violet register","dd9efa",.0,.30,1.5)
A.paint("Cartographer horizon cue","97e7dd",.0,.28,1.1)
A.start("cartographer")
torso=A.jt("Torso",(0,0,1.78))
head=A.jt("Head",(0,.28,2.72),torso)
# A narrow open waist contrasts with the armored upper surveying assembly.
A.shell("Tapered instrument chassis",[(.95,.25,.31),(1.25,.47,.42),(1.86,.54,.49),(2.19,.41,.37),(2.34,.24,.29)],"Cartographer ceramic dusk",torso,12,.63,True,.015)
A.cylinder("Central calibrated stem",(0,0,1.05),(0,0,2.35),.115,"Cartographer patinated brass",torso,v=12)
for z,r in [(1.24,.47),(1.64,.56),(2.04,.47)]:
    A.torus("Fine gimbal collar",(0,0,z),r,.028,"Cartographer patinated brass",torso,axis="Z",seg=18,small=6)
# Three faceted floating laminae form a triangular optical crown (not a face).
A.cylinder("Optical crown axle",(0,.10,2.70),(0,.52,2.70),.63,"Cartographer void lens",head,v=18)
A.torus("Main sight index",(0,.59,2.70),.60,.070,"Cartographer patinated brass",head,axis="Y",seg=32,small=8)
A.torus("Interior violet index",(0,.66,2.70),.47,.034,"Cartographer violet register",head,axis="Y",seg=28,small=6)
A.cylinder("Prismatic aperture",(0,.55,2.70),(0,.73,2.70),.32,"Cartographer horizon cue",head,r2=.26,v=3,bevelw=.008)
for k in range(12):
    a=2*pi*k/12
    pos=(.54*cos(a),.66,2.70+.54*sin(a))
    A.box("Engraved index tooth",pos,(.045,.04,.085),"Cartographer enamel",head,.004,rot=(0,-a,0))
for k in range(3):
    a=pi/2+k*2*pi/3
    x,z=.82*cos(a),2.70+.82*sin(a)
    pts=[(x-.16*cos(a+pi/2),z-.16*sin(a+pi/2)),(1.03*cos(a),2.70+1.03*sin(a)),(x+.16*cos(a+pi/2),z+.16*sin(a+pi/2)),(.60*cos(a),2.70+.60*sin(a))]
    A.profile("Triangular crown calibration vane",pts,.0,.32,"Cartographer enamel",head,.016)
    A.cylinder("Crown seam",(.65*cos(a),.39,2.70+.65*sin(a)),(.95*cos(a),.39,2.70+.95*sin(a)),.022,"Cartographer horizon cue",head,v=6,bevelw=0)
# Two large split crescent instrument arms are physical articulated assemblies.
for side in [-1,1]:
    tag="R" if side==1 else "L"
    shoulder=(side*.49,.03,2.08);elbow=(side*.80,.11,1.73)
    arm=A.jt("Arm."+tag,shoulder,torso)
    fore=A.jt("Forearm."+tag,elbow,arm)
    A.ell("Shoulder gimbal",shoulder,(.29,.31,.31),"Cartographer patinated brass",arm,seg=14,rings=8)
    A.cylinder("Sail actuator",shoulder,elbow,.095,"Cartographer ceramic dusk",arm,r2=.07,v=10)
    out=[(side*.57,2.20),(side*.84,2.47),(side*1.13,2.09),(side*1.18,1.33),(side*.91,1.10),(side*.73,1.42),(side*.85,1.79)]
    if side==-1:out=list(reversed(out))
    A.profile("Swept porcelain surveying blade",out,.03,.24,"Cartographer enamel",fore,.020)
    run=[(side*.82,.28,2.15),(side*1.03,.28,1.96),(side*1.06,.28,1.43),(side*.92,.28,1.25)]
    A.tube("Swept illuminated ruling",run,.021,"Cartographer violet register",fore,8)
    for k in range(3):
        A.box("Milled numbering tab",(side*(.94+.04*k),.25,1.53+.15*k),(.08,.025,.035),"Cartographer patinated brass",fore,.003)
# Tripod load path with broad feet. The third leg is rear-mounted; offsets
# and clip phases give the gait a visibly asymmetric surveyor character.
for k,a in enumerate([pi/6,5*pi/6,3*pi/2]):
    direction=(cos(a),sin(a))
    hip=(.34*direction[0],.34*direction[1],1.23)
    knee=(.84*direction[0],.84*direction[1],.72)
    foot=(1.08*direction[0],1.08*direction[1],.13)
    tag="R" if k==0 else "L" if k==1 else "A"
    upper=A.jt("Leg."+tag,hip,torso);lower=A.jt("Shin."+tag,knee,upper);ft=A.jt("Foot."+tag,foot,lower)
    A.ell("Radial hip joint",hip,(.29,.29,.29),"Cartographer patinated brass",upper,seg=14,rings=8)
    A.cylinder("Tripod main strut",hip,knee,.12,"Cartographer ceramic dusk",upper,r2=.10,v=12)
    A.cylinder("Exposed chrome servo",(hip[0]*.96,hip[1]*.96,hip[2]-.10),(knee[0]*.91,knee[1]*.91,knee[2]+.05),.047,"Cartographer patinated brass",upper,v=8)
    A.ell("Knee cap",knee,(.26,.26,.26),"Cartographer enamel",lower,seg=12,rings=6)
    A.cylinder("Calibrated tibia",knee,foot,.10,"Cartographer ceramic dusk",lower,r2=.07,v=10)
    A.box("Wide rubber tripod foot",foot,(.34,.41,.20),"Cartographer void lens",ft,.032,rot=(0,0,a-pi/2))
    A.box("Foot contact plate",(foot[0],foot[1],.235),(.25,.28,.045),"Cartographer enamel",ft,.010,rot=(0,0,a-pi/2))
A.export_current("cartographer","cartographer")

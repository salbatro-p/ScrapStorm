"""Original listening sentinel, an aperture and articulated echo panels.
No copied characters/models. Original geometry and five motor clips."""
import os,sys
from pathlib import Path
from math import pi,sin,cos
sys.path.insert(0,str(Path(__file__).parent));os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A
A.paint("Listener ceramic","B6BFCC",.23,.49,grain=True)
A.paint("Listener ink alloy","202D43",.47,.53,grain=True)
A.paint("Listener aged brass","967548",.72,.40,grain=True)
A.paint("Listener signal cyan","66DCD5",.04,.31,.95)
A.paint("Listener dark glass","161B32",.24,.40,grain=True)
A.paint("Listener caution amber","E3AC72",0,.40,.72)
A.start("orisonwarden")
torso=A.jt("Torso",(0,0,1.45));head=A.jt("Head",(0,0,2.62),torso)
A.shell("Signal spine",[(1.1,.31,.18),(1.32,.4,.27),(1.67,.35,.28),(2.15,.46,.29),(2.48,.34,.2),(2.59,.18,.15)],"Listener ink alloy",torso,12,.8,True,.015)
# Two concentric torso aperture rings face the camera in original authored mesh.
for rad,band,mat in [(.43,.08,"Listener aged brass"),(.34,.045,"Listener ceramic"),(.22,.035,"Listener signal cyan")]:
 pts=[(rad*cos(2*pi*j/32),.35,1.99+rad*sin(2*pi*j/32)) for j in range(33)]
 A.tube("Concentric listening aperture",pts,band,mat,torso,10)
A.ell(" recessed diaphragm",(0,.34,2.0),(.26,.07,.26),"Listener dark glass",torso,seg=20,rings=10)
A.ell("Core transducer",(0,.42,2.0),(.105,.045,.105),"Listener signal cyan",torso,seg=16,rings=8)
for side in [-1,1]:
 A.profile("Tall perforated shoulder panel",[(side*.30,2.30),(side*.61,2.63),(side*.97,2.54),(side*.94,2.06),(side*.52,1.78)],-.10,.13,"Listener ceramic",torso,.023)
 for j in range(3):
  A.box("Signal ladder",(side*(.65+.06*j),.16,2.38-j*.145),(.16,.041,.062),"Listener ink alloy",torso,.008)
 A.tube("Panel conductor",[(side*.39,-.21,1.50),(side*.63,-.17,1.66),(side*.62,-.13,2.05)],.043,"Listener aged brass",torso,10)
# No humanoid face: oval acoustic bowl, crown petals and axial emitter.
A.shell("Oval listening bowl",[(2.52,.18,.13),(2.68,.30,.23),(2.94,.46,.27),(3.12,.39,.22),(3.25,.16,.12)],"Listener ink alloy",head,16,.8,True,.014)
for rad,band,mat in [(.40,.055,"Listener aged brass"),(.31,.038,"Listener signal cyan"),(.21,.026,"Listener ceramic")]:
 pts=[(rad*cos(2*pi*j/32),.305,2.91+rad*sin(2*pi*j/32)) for j in range(33)]
 A.tube("Circular waveguide",pts,band,mat,head,10)
A.ell("Aperture center",(0,.32,2.92),(.13,.08,.13),"Listener dark glass",head,seg=16,rings=8)
A.ell("Axial receiver",(0,.40,2.92),(.07,.06,.07),"Listener caution amber",head,seg=14,rings=7)
for side in [-1,1]:
 A.profile("Splayed antenna petal",[(side*.31,3.01),(side*.55,3.53),(side*.79,3.40),(side*.63,2.91),(side*.43,2.83)],-.09,.08,"Listener ceramic",head,.017)
 A.tube("Petal signal edge",[(side*.39,.11,3.09),(side*.57,.11,3.42),(side*.69,.11,3.38)],.019,"Listener signal cyan",head,8)
 sh=(side*.69,0,2.22);el=(side*.98,.025,1.72);wr=(side*1.05,.18,1.19)
 arm=A.jt("Arm."+("L" if side<0 else "R"),sh,torso);fore=A.jt("Forearm."+("L" if side<0 else "R"),el,arm)
 A.ell("Suspended gimbal",sh,(.24,.22,.25),"Listener aged brass",arm,seg=14,rings=8)
 A.cylinder("Lateral arm link",sh,el,.105,"Listener ink alloy",arm,v=12)
 A.profile("Rounded arm fairing",[(side*.57,2.15),(side*.77,2.20),(side*1.03,1.83),(side*.84,1.75)],.08,.19,"Listener ceramic",arm,.018)
 A.ell("Wrist gimbal",el,(.19,.20,.19),"Listener aged brass",fore,seg=12,rings=7)
 A.cylinder("Precision forearm",el,wr,.11,"Listener ink alloy",fore,v=12)
 A.profile("Aperture paddle",[(side*.88,1.65),(side*1.17,1.65),(side*1.26,1.29),(side*1.13,1.04),(side*.94,1.08)],.11,.24,"Listener ceramic",fore,.016)
 for j in range(3):A.box("Paddle stripe",(side*1.07,.265,1.24+j*.11),(.18,.022,.026),"Listener signal cyan",fore,.004)
 hip=(side*.29,0,1.26);knee=(side*.48,.04,.62);foot=(side*.50,.10,.14)
 tag="L" if side<0 else "R";leg=A.jt("Leg."+tag,hip,torso);shin=A.jt("Shin."+tag,knee,leg);ft=A.jt("Foot."+tag,foot,shin)
 A.cylinder("Outrigger upper strut",hip,knee,.125,"Listener ink alloy",leg,v=10)
 A.profile("Angled balancing fairing",[(side*.26,1.19),(side*.41,1.22),(side*.59,.71),(side*.44,.68)],.09,.22,"Listener ceramic",leg,.016)
 A.ell("Knee acoustic bearing",knee,(.21,.20,.19),"Listener aged brass",shin,seg=12,rings=7)
 A.cylinder("Stabilizer leg",knee,foot,.11,"Listener ink alloy",shin,v=10)
 A.profile("Tibial panel",[(side*.38,.58),(side*.57,.57),(side*.62,.22),(side*.43,.18)],.08,.20,"Listener ceramic",shin,.015)
 A.box("Broad tripod shoe",foot,(.46,.67,.24),"Listener ink alloy",ft,.023)
 A.box("Toe sensor",(foot[0],foot[1]+.26,.205),(.29,.10,.065),"Listener caution amber",ft,.012)
A.export_current("orisonwarden","orisonwarden")

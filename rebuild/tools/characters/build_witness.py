"""Original Afterlight guardian. Blender batch, same authored rigid-joint pipeline.
Run: blender -b -t 2 --python tools/characters/build_witness.py
A suspended mineral instrument, not a recolored human robot.
"""
import os,sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
os.environ["SCRAP_ACTORS"]="__no_builtin__"
import build_characters as A
from math import pi,sin,cos
A.paint("Witness obsidian","252d3e",.3,.43,grain=True)
A.paint("Witness shale","6d7487",.15,.66,grain=True)
A.paint("Witness pale lamina","c7bba4",.23,.38,grain=True)
A.paint("Witness lattice","708c9e",.75,.44,grain=True)
A.paint("Witness memory core","a5f5ec",.0,.35,1.6)
A.paint("Witness query light","f3cf91",.0,.31,1.35)
A.start("witness")
root=A.jt("Torso",(0,0,1.55))
head=A.jt("Head",(0,.04,2.58),root)
# Mineral facets with asymmetric fracture seams. Each cell is deliberately shaped.
def stone(name,center,scale,mat,j,phase=0):
    x,y,z=center;sx,sy,sz=scale
    verts=[(x,y,z+sz*.55)]
    for band,r in [(.24,.82),(-.05,1),(-.4,.63)]:
        for k in range(7):
            a=k*2*pi/7+phase
            f=1+.13*sin(k*11.9+phase*3+band*12)
            verts.append((x+sx*.5*r*f*cos(a),y+sy*.5*r*f*sin(a),z+sz*band+sz*.05*cos(k*4+phase)))
    verts.append((x+.06*sx,y-.10*sy,z-sz*.52))
    faces=[]
    for k in range(7):
        n=(k+1)%7;faces.append((0,1+k,1+n))
        for b in range(2):
            i=1+b*7
            faces.extend([(i+k,i+7+k,i+n),(i+n,i+7+k,i+7+n)])
        faces.append((15+k,22,15+n))
    A.mesh(name,verts,faces,mat,j,False)
# Open axial core assembly instead of a conventional chest.
A.cylinder("Suspended axial axle",(0,0,.77),(0,0,2.43),.10,"Witness lattice",root,v=12)
for side in (-1,1):
    stone("Split upper armor",(side*.34,0,2.0),(.56,.60,.94),"Witness obsidian",root,side*.5)
    stone("Lower lamina",(side*.26,-.06,1.17),(.38,.46,.58),"Witness shale",root,side*.8)
    for k in range(3):
        z=1.66+k*.20
        A.cylinder("Exposed memory bridge",(side*.13,-.34,z),(side*.48,-.34,z+.1),.023,"Witness query light",root,v=6,bevelw=0)
A.ell("Memory core",(0,.165,1.75),(.37,.40,.53),"Witness memory core",root,seg=16,rings=8)
for r,z in [(.43,1.48),(.47,1.97)]:
    A.torus("Core gimbal",(0,0,z),r,.028,"Dull brass edge",root,axis='Z',seg=24,small=6)
# Head is a faceted aperture with a single vertical eye and suspended crown.
stone("Visor casing",(0,0,2.66),(.62,.58,.65),"Witness pale lamina",head,.2)
A.box("Vertical aperture",(0,.31,2.68),(.14,.10,.38),"Witness obsidian",head,w=.027)
A.box("Optical register",(0,.367,2.69),(.045,.019,.28),"Witness memory core",head,w=.009)
for side in [-1,1]:
    stone("Crown fragment",(side*.29,-.02,2.97),(.19,.24,.37),"Witness lattice",head,side)
    A.cylinder("Crown link",(side*.19,.0,2.72),(side*.30,-.01,2.99),.034,"Dull brass edge",head,v=8)
    label="R" if side==1 else "L"
    arm=A.jt("Arm."+label,(side*.55,0,2.12),root)
    fore=A.jt("Forearm."+label,(side*.87,0,1.64),arm)
    A.ell("Arm pivots",(side*.56,0,2.12),(.25,.28,.25),"Witness lattice",arm,seg=12,rings=6)
    stone("Long shoulder blade",(side*.73,.02,1.94),(.40,.45,.72),"Witness pale lamina",arm,side*.6)
    A.cylinder("Arm linkage",(side*.75,0,1.81),(side*.87,0,1.65),.068,"Witness lattice",arm,v=10)
    stone("Witness claw",(side*.88,.08,1.37),(.38,.48,.73),"Witness obsidian",fore,side*1.8)
    A.cylinder("Claw edge",(side*.94,.27,1.62),(side*.85,.28,1.22),.023,"Witness memory core",fore,v=6,bevelw=0)
    # Lower paired vanes taper to separate crystals and hover away from terrain.
    vane=A.jt("Leg."+label,(side*.25,-.06,1.08),root)
    stone("Hover vane",(side*.40,-.07,.63),(.39,.47,.99),"Witness shale",vane,side*2)
    stone("Vane luminous inset",(side*.41,.15,.49),(.16,.18,.55),"Witness memory core",vane,side*.3)
    A.cylinder("Vane hinge",(side*.18,-.09,1.21),(side*.34,-.07,.92),.08,"Witness lattice",vane,v=10)
A.export_current("witness","witness")

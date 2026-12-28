"""Original opaque Cinder foundry machine atlas. Baked bevels and recesses;
no third-party imagery or real-world branding. Upper furnace, lower two
distinct turbine maintenance panels, with gutters between the regions.
"""
from pathlib import Path
import math, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
N=1024
im=Image.new('RGB',(N,N),(29,34,36))
d=ImageDraw.Draw(im)
height=Image.new('L',(N,N),128);h=ImageDraw.Draw(height)
rng=random.Random(92631)
def rect(r,fill,border=(22,25,28),width=3,level=150):
    d.rectangle(r,fill=fill,outline=border,width=width);h.rectangle(r,fill=level,outline=82,width=width)
def inset(r,fill=(42,50,51),edge=(103,96,81),width=5):
    x0,y0,x1,y1=r
    rect(r,fill,edge,width,120)
    d.line((x0+width,y0+width,x1-width,y0+width),fill=(150,127,94),width=2)
    d.line((x0+width,y1-width,x1-width,y1-width),fill=(20,24,27),width=3)
def bolt(x,y,r=5):
    d.ellipse((x-r,y-r,x+r,y+r),fill=(35,37,38),outline=(127,125,109),width=2)
    d.line((x-r//2,y+1,x+r//2,y-1),fill=(17,23,25),width=2)
    h.ellipse((x-r,y-r,x+r,y+r),fill=164)
def copper_pipe(points,width=20):
    d.line(points,fill=(21,25,27),width=width+10,joint='curve')
    d.line(points,fill=(113,65,44),width=width,joint='curve')
    d.line([(x-2,y-3) for x,y in points],fill=(181,115,67),width=max(2,width//4),joint='curve')
    h.line(points,fill=172,width=width,joint='curve')
def vents(r,n,vertical=False):
    x0,y0,x1,y1=r
    inset(r,(24,28,32),(83,90,87))
    for j in range(n):
        if vertical:
            x=round(x0+12+j*(x1-x0-24)/max(n-1,1))
            rect((x-3,y0+10,x+3,y1-10),(83,97,95),(35,45,49),1,170)
        else:
            y=round(y0+12+j*(y1-y0-24)/max(n-1,1))
            rect((x0+10,y-3,x1-10,y+3),(85,95,91),(34,41,43),1,170)
def lamp(r,color):
    x0,y0,x1,y1=r;rect((x0-4,y0-4,x1+4,y1+4),(21,24,27),(81,78,64),2,140);rect(r,color,color,1,158)
# Furnace UV region: 16,16 .. 1007,490. Monument not an interactable panel.
rect((16,16,1007,490),(46,53,53),(111,100,81),7)
for i in range(7):
    x=32+i*139
    inset((x,33,x+124,474),(48,56,57),(74,79,74),5)
    for y in (45,462):bolt(x+13,y,4);bolt(x+111,y,4)
for side in (0,1):
    cx=180 if side==0 else 843
    vents((cx-102,65,cx+102,426),13,True)
    copper_pipe([(cx-131,58),(cx-131,130),(cx-104,152),(cx-104,366),(cx-131,396),(cx-131,444)],18)
    for j in range(4):lamp((cx-65,78+j*15,cx-51,85+j*15),(77,132,129))
# Huge central heat wheel with separate concentric recessed segments.
cx,cy=512,253
for rad,fill,outline,width in [(221,(28,32,36),(94,94,78),7),(201,(61,67,66),(148,121,82),7),(179,(27,35,39),(37,47,49),5),(143,(49,66,67),(111,119,102),6)]:
    d.ellipse((cx-rad,cy-rad,cx+rad,cy+rad),fill=fill,outline=outline,width=width)
    h.ellipse((cx-rad,cy-rad,cx+rad,cy+rad),fill=150 if rad%2 else 118)
for j in range(16):
    a=math.radians(j*22.5)
    pts=[(round(cx+math.cos(a+b)*r),round(cy+math.sin(a+b)*r)) for b,r in [(-.09,152),(-.08,190),(.08,190),(.09,152)]]
    d.polygon(pts,fill=(151,102,66),outline=(77,61,49));h.polygon(pts,fill=177)
for j in range(10):
    a=math.radians(j*36)
    points=[(round(cx+math.cos(a)*r),round(cy+math.sin(a)*r)) for r in (40,130)]
    d.line(points,fill=(18,24,29),width=17);d.line(points,fill=(104,117,112),width=11)
d.ellipse((cx-71,cy-71,cx+71,cy+71),fill=(25,34,38),outline=(158,110,67),width=9)
for r,col in [(49,(124,76,45)),(33,(214,128,59)),(17,(240,174,91))]:
    d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=col)
for x in (365,660):
    copper_pipe([(x,51),(x,88),(x+(-28 if x<512 else 28),116)],16)
    copper_pipe([(x,454),(x,420),(x+(-28 if x<512 else 28),392)],16)
# Two turbine identities: narrow panel variants with large visual hierarchy.
for idx in range(2):
    x0=16+idx*512;y0=528;x1=x0+479;y1=1007;cx=x0+239
    rect((x0,y0,x1,y1),(47,55,55),(110,103,82),5)
    inset((x0+15,y0+16,x1-15,y1-17),(43,50,50),(81,86,80),4)
    vents((x0+30,y0+39,x0+138,y1-42),10,idx==1)
    vents((x1-138,y0+39,x1-30,y1-42),10,idx==0)
    copper_pipe([(cx-80,y0+39),(cx-80,y0+105),(cx-41,y0+143),(cx-41,y1-130),(cx-80,y1-95),(cx-80,y1-39)],23)
    copper_pipe([(cx+80,y0+39),(cx+80,y0+105),(cx+41,y0+143),(cx+41,y1-130),(cx+80,y1-95),(cx+80,y1-39)],23)
    inset((cx-33,y0+143,cx+33,y1-143),(21,33,37),(107,109,87),3)
    for j in range(6):lamp((cx-18,y0+154+j*26,cx+18,y0+166+j*26),(113,176,164) if idx==0 else (219,152,81))
    for x in (x0+25,x1-25):
        for y in (y0+25,y1-25):bolt(x,y,6)
# restrained low-frequency hand-painted surface variation, not subpixel noise
a=np.asarray(im,dtype=np.float32)
field=np.array([[rng.uniform(-6,6) for _ in range(16)] for _ in range(16)])
field=np.asarray(Image.fromarray((field+32).astype('uint8')).resize((N,N),Image.Resampling.BICUBIC),dtype=float)-32
im=Image.fromarray(np.clip(a+field[...,None],0,255).astype('uint8'))
im.save(out/'cinder_machine_albedo.png',optimize=True)
im.resize((512,512),Image.Resampling.LANCZOS).save(out/'cinder_machine_mobile.png',optimize=True)
H=np.asarray(height.filter(ImageFilter.GaussianBlur(1.2)),dtype=float)/255
gy,gx=np.gradient(H);normal=np.stack((-gx*4,gy*4,np.ones_like(gx)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
Image.fromarray(np.clip((normal*.5+.5)*255,0,255).astype('uint8')).save(out/'cinder_machine_normal.png',optimize=True)

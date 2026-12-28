from PIL import Image,ImageDraw,ImageFilter
import random,sys,math
from pathlib import Path
out=Path(sys.argv[1]);out.mkdir(exist_ok=True,parents=True)
S=512
def grain(base,seed):
 r=random.Random(seed);im=Image.new("RGB",(S,S));p=im.load()
 for y in range(S):
  for x in range(S):
   q=r.gauss(0,2.2)+1.1*math.sin(x*.113)+2.0*math.sin(y*.049)
   p[x,y]=tuple(max(0,min(255,int(c+q))) for c in base)
 return im
def panel(draw,rect,fill,edge,highlight):
 x,y,x2,y2=rect
 draw.rounded_rectangle(rect,radius=10,fill=fill,outline=edge,width=5)
 draw.line((x+10,y+5,x2-10,y+5),fill=highlight,width=2)
 draw.line((x+5,y+10,x+5,y2-10),fill=highlight,width=2)
 draw.line((x2-4,y+10,x2-4,y2-10),fill=(14,18,25),width=3)
 draw.line((x+10,y2-4,x2-10,y2-4),fill=(14,18,25),width=3)
 for a,b in [(x+15,y+15),(x2-15,y+15),(x+15,y2-15),(x2-15,y2-15)]:
  draw.ellipse((a-4,b-4,a+4,b+4),fill=(79,87,100),outline=(14,18,26))
def floor0():
 im=grain((29,35,48),1);d=ImageDraw.Draw(im)
 for y in range(0,S,256):
  for x in range(0,S,256):
   panel(d,(x+4,y+4,x+252,y+252),(42,49,66),(22,28,39),(72,81,97))
   d.rectangle((x+18,y+18,x+238,y+238),outline=(53,62,77),width=2)
   for k in range(5):d.line((x+28+k*7,y+231,x+28+k*7,y+240),fill=(112,101,70),width=2)
 return im
def floor1():
 im=grain((45,38,43),2);d=ImageDraw.Draw(im)
 for y in range(0,S,128):
  panel(d,(3,y+3,508,y+124),(49,43,54),(27,26,35),(79,66,74))
  for x in range(36,485,32):
   d.rounded_rectangle((x,y+22,x+8,y+105),radius=3,fill=(32,29,37),outline=(63,54,64))
 return im
def floor2():
 im=grain((32,43,49),3);d=ImageDraw.Draw(im)
 for y in range(0,S,256):
  for x in range(0,S,256):
   panel(d,(x+4,y+4,x+252,y+252),(40,53,60),(23,34,41),(77,97,102))
   for r in (24,56,86):
    d.ellipse((x+128-r,y+128-r,x+128+r,y+128+r),outline=(67,86,90),width=2)
   for ang in range(0,360,45):
    a=math.radians(ang);d.line((x+128+86*math.cos(a),y+128+86*math.sin(a),x+128+106*math.cos(a),y+128+106*math.sin(a)),fill=(111,95,62),width=3)
 return im
def wall():
 im=grain((25,31,45),4);d=ImageDraw.Draw(im)
 panel(d,(5,5,506,506),(43,49,65),(19,25,37),(72,78,94))
 panel(d,(18,23,493,391),(35,43,60),(24,30,44),(66,77,93))
 for x in (36,460):
  d.rectangle((x,52,x+12,366),fill=(20,29,42));d.line((x+2,54,x+2,365),fill=(90,91,82),width=2)
 d.rectangle((25,410,486,486),fill=(32,38,51),outline=(66,67,79),width=2)
 for x in range(40,465,25):d.line((x,422,x+12,472),fill=(13,22,33),width=5)
 return im
def shell():
 im=grain((75,78,90),5);d=ImageDraw.Draw(im)
 panel(d,(2,2,509,509),(103,107,122),(36,43,58),(154,163,176))
 for y in (20,488):d.line((24,y,488,y),fill=(111,102,74),width=4)
 for x in (42,475):
  d.line((x,42,x,470),fill=(61,70,84),width=3)
 for x in range(72,452,42):d.line((x,48,x+17,64),fill=(79,84,96),width=3)
 return im
for name,func in [('survey',floor0),('baffle',floor1),('reply',floor2),('wall',wall),('shell',shell)]:
 im=func();im.save(out/(name+'.png'),optimize=True)

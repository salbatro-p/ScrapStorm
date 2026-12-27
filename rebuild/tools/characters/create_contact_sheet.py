# Composites only actual Blender render cards, no generated illustrations.
import json, pathlib
from PIL import Image, ImageDraw, ImageFont
D=pathlib.Path(__file__).resolve().parents[2]/'docs'
A=json.loads((D/'character-metrics.json').read_text())['actors']
titles={'hero':'SAQR / ATTEMPT 12','nora':'NORA / SHIP TECHNICIAN','zez':'ZEZ / SERVICE DRONE','patrol':'HULL SENTINEL','erased':'ERASED / CORRUPTED','beast':'RAIL MAW','rust':'THE RUST LOCK','silence':'THE SILENT LOCK','zero':'ATTEMPT ZERO','captain':'THE CAPTAIN'}
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def F(n,b=False):return ImageFont.truetype(BOLD if b else FONT,n)
def heading(im,title,sub):
 d=ImageDraw.Draw(im);d.text((38,26),title,font=F(34,True),fill='#eadfc7');d.text((40,75),sub,font=F(17),fill='#8baab8')
 return d
def card(im,d,img,box,label,detail=None):
 x,y,w,h=box;d.rounded_rectangle((x,y,x+w,y+h),radius=11,fill='#202b34',outline='#394750',width=1)
 img=Image.open(img).convert('RGB');img.thumbnail((w-12,h-61),Image.Resampling.LANCZOS)
 im.paste(img,(x+(w-img.width)//2,y+6))
 d.text((x+12,y+h-47),label,font=F(18,True),fill='#f3d8a5')
 if detail:d.text((x+12,y+h-22),detail,font=F(14),fill='#9db4bd')
def roster():
 im=Image.new('RGB',(2240,1270),'#141b22')
 d=heading(im,'SCRAPSTORM  /  THE LAST SPARK','ART PASS 2  •  REAL IMPORTED GLB RENDERS  •  Blender 4.3 Cycles  •  Normalized portrait framing')
 for i,a in enumerate(A):
  x=34+(i%5)*441;y=120+(i//5)*558
  h=a['maximum_xyz_m'][1]-a['minimum_xyz_m'][1]
  card(im,d,D/'character-render'/(a['name']+'.png'),(x,y,419,530),titles[a['name']],f'{h:.2f} m  •  {a["triangles"]:,} tris  •  {a["draw_surfaces"]} surfaces')
 im.save(D/'character-roster-contact.png',optimize=True)
def compare():
 names=['nora','rust','silence','zero','captain','erased']
 im=Image.new('RGB',(2140,1110),'#141b22')
 d=heading(im,'SCRAPSTORM  /  SCULPTURAL REVISION','Art pass 1 compared against art pass 2  •  Same imported-model render setup and consistent framing')
 for i,n in enumerate(names):
  x=22+(i%3)*704;y=110+(i//3)*490
  for k,folder,label in [(0,'character-render-v1','01 / FIRST PASS'),(1,'character-render','02 / REVISED')]:
   card(im,d,D/folder/(n+'.png'),(x+k*341,y+30,326,440),label)
  d.text((x,y+2),titles[n],font=F(20,True),fill='#e9dfc9')
 im.save(D/'character-roster-before-after.png',optimize=True)
def closeups():
 names=['nora','hero','rust','silence','zero','captain','erased']
 im=Image.new('RGB',(2080,1240),'#141b22')
 d=heading(im,'SCRAPSTORM  /  MATERIAL & HELMET REVIEW','Actual close-ups of re-imported final GLBs  •  No concept-art substitutes')
 for i,n in enumerate(names):
  x=23+(i%4)*514;y=109+(i//4)*552
  card(im,d,D/'character-render'/(n+'-close.png'),(x,y,493,520),titles[n])
 im.save(D/'character-roster-closeup.png',optimize=True)
roster();compare();closeups()

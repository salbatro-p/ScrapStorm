"""Measure projected alpha silhouettes and compose actual 960x540 render crops (1:1 pixels)."""
import os,json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[2]
D=ROOT/'docs'
R=Path(os.environ.get('SCRAP_LOD_RENDER_OUT',D/'character-lod1-renders'))
M=Path(os.environ.get('SCRAP_LOD_METRICS',D/'character-lod1-metrics.json'))
rows=json.loads(M.read_text())['actors'];names=[x['name'] for x in rows]
result=[];summary={}
for n in names:
    summary[n]={}
    for v in ('front','side'):
        a=np.array(Image.open(R/f'{n}-{v}-near.png').convert('RGBA'))
        b=np.array(Image.open(R/f'{n}-{v}-lod1.png').convert('RGBA'))
        assert a.shape==b.shape==(540,960,4)
        ma=a[:,:,3]>127;mb=b[:,:,3]>127
        both=ma&mb;either=ma|mb;iou=float(both.sum()/either.sum())
        area_ratio=float(mb.sum()/ma.sum())
        mae=float(np.abs(a[:,:,:3].astype(float)-b[:,:,:3].astype(float))[both].mean())
        assert iou>=.94,(n,v,iou)
        rec=dict(actor=n,view=v,camera_distance_m=12,resolution=[960,540],near_mask_pixels=int(ma.sum()),lod1_mask_pixels=int(mb.sum()),iou=round(iou,5),area_ratio=round(area_ratio,5),mean_rgb_abs_difference_on_mask_overlap_0_to_255=round(mae,3))
        result.append(rec);summary[n][v]=rec
(D/'character-lod1-silhouette.json').write_text(json.dumps({"scope":"matched alpha masks from actual Blender-imported GLBs at 12 m; no geometry scaling, camera positions identical for each pair; image crop only, not Godot FPS.","views":result},indent=2)+"\n")
W,H=1432,1918;im=Image.new('RGB',(W,H),'#111b22');d=ImageDraw.Draw(im)
fp='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';fb='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
F=lambda n,b=False:ImageFont.truetype(fb if b else fp,n)
d.text((24,19),'SCRAPSTORM  /  CHARACTER LOD1 DISTANCE GATE',font=F(28,True),fill='#f0ddc2')
d.text((25,59),'Actual imported geometry  •  matched 12m camera  •  960×540 render  •  1:1 pixel crops, no rescaling',font=F(16),fill='#98b2bd')
labels=['NEAR FRONT','LOD1 FRONT','NEAR SIDE','LOD1 SIDE']
for i,l in enumerate(labels):d.text((24+i*351,92),l,font=F(16,True),fill='#e1c184')
for i,r in enumerate(rows):
    n=r['name'];y=118+i*255
    d.rounded_rectangle((12,y,1421,y+239),radius=8,fill='#202d36',outline='#3b515c',width=1)
    for k,(view,label) in enumerate([('front','near'),('front','lod1'),('side','near'),('side','lod1')]):
        a=Image.open(R/f'{n}-{view}-{label}.png').convert('RGBA')
        # identical fixed crop around locked camera center; enough margins for largest boss
        a=a.crop((300,155,660,385))
        im.paste(a,(12+k*351,y),a)
    title=n.upper()+f"   {r['near']['triangles']:,} → {r['lod1']['triangles']:,} tris   |   {r['near']['surfaces']} → {r['lod1']['surfaces']} surfaces   |   front/side silhouette IoU {summary[n]['front']['iou']:.3f}/{summary[n]['side']['iou']:.3f}"
    d.text((24,y+217),title,font=F(15,True),fill='#e7d5b7')
im.save(D/'character-lod1-distance-sheet.png',optimize=True)
print('silhouette views',len(result),'worst IoU',min(v['iou'] for v in result),'mean IoU',sum(v['iou'] for v in result)/len(result))

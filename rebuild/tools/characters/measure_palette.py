"""Matched real Godot WebGL screenshots. Relative luma is 0–255 display luma, not WCAG or physical screen luminance."""
import argparse,json
from pathlib import Path
from PIL import Image
import numpy as np
p=argparse.ArgumentParser();p.add_argument('before',type=Path);p.add_argument('after',type=Path);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
def rgb(path):return np.asarray(Image.open(path).convert('RGB'),dtype=float)
def luma(m):return m@np.array([.2126,.7152,.0722])
a0=json.loads((a.before/'summary.json').read_text());b0=json.loads((a.after/'summary.json').read_text())
assert len(a0['rows'])==len(b0['rows'])==12 and not a0['errors'] and not b0['errors']
assert a0['rows']==b0['rows'],'Draw count/profile/asset/LOD mismatch'
rows=[]
for i in range(0,12,2):
 r=a0['rows'][i];x,y=rgb(a.before/f'frame-{i}.png'),rgb(a.after/f'frame-{i}.png')
 bg,bgnew=rgb(a.before/f'frame-{i+1}.png'),rgb(a.after/f'frame-{i+1}.png')
 # Center actor only; no cast shadow or nearby scene detail.
 m=np.any(abs(x-bg)>8,axis=2)
 m[:175]=False;m[343:]=False;m[:,:440]=False;m[:,520:]=False
 l,n,lb=luma(x),luma(y),luma(bg);dark=m&(l<35);bright=m&(l>85)
 assert m.sum()>200 and dark.sum()>100
 sep=float(np.mean(abs(l-lb)[m]));sep2=float(np.mean(abs(n-lb)[m]))
 rows.append({**r,'mask_pixels':int(m.sum()),'dark_pixels':int(dark.sum()),'dark_luma_median_before':float(np.median(l[dark])),'dark_luma_median_after':float(np.median(n[dark])),'background_mean_separation_before':sep,'background_mean_separation_after':sep2,'bright_luma_mean_absolute_change':float(np.mean(abs(n-l)[bright])) if bright.any() else None,'hidden_world_max_delta':float(abs(bg-bgnew).max()),'draws_before':r['draws'],'draws_after':b0['rows'][i]['draws']})
a.output.write_text(json.dumps({'rows':rows,'draws_exact':True,'errors':[]},indent=2)+'\n')
for r in rows:print(r['role'],r['profile'],r['distance'],r['lod'],'dark_luma',round(r['dark_luma_median_before'],2),'→',round(r['dark_luma_median_after'],2),'sep',round(r['background_mean_separation_before'],2),'→',round(r['background_mean_separation_after'],2),'bright delta',r['bright_luma_mean_absolute_change'],'draw',r['draws_before'])

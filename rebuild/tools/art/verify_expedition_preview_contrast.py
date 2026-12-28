"""Conservative contrast bound for actual rasterised thumbnail backdrops.
This is not native Android accessibility certification.
Run with Python, Pillow, NumPy against game/assets/ui/expeditions.
The regions are the actual logical UI mapping (560x280 asset, 274x134 card).
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
COLORS = ['8eb7c8','c88c5d','a5d9e3','809fb5','d5bb82','b3a2e7','90c8b0','d4a5e6','e2b276']
def luminance(a):
    a=np.asarray(a,dtype=float)/255
    return np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)@np.array([.2126,.7152,.0722])
def estimate(folder):
    records=[]
    count=len(list(folder.glob("sector_*.jpg")))
    assert count in (8,9)
    width=448 if count>8 else 560
    for i in range(count):
        p=folder/f'sector_{i+1:02}.jpg'
        img=np.asarray(Image.open(p).convert('RGB')); assert img.shape==(280,width,3)
        tint=np.array([int(COLORS[i][k:k+2],16) for k in (0,2,4)])
        tint=tint+(255-tint)*.22
        l=luminance(img);fg=luminance(tint)
        row={'sector':i+1,'number':float((fg+.05)/(l[4:76,18:84].max()+.05)),
             'icon':float((fg+.05)/(l[10:84,width-114:width-20].max()+.05)),
             'footer':float((fg+.05)/(l[205:,:].max()+.05)),
             'title':float((luminance([246,236,216])+.05)/(l[82:200,:].max()+.05))}
        records.append(row)
    return records
if __name__=='__main__':
    data=estimate(Path(sys.argv[1]))
    fails=[(r['sector'],metric,r[metric]) for r in data for metric in ('number','icon','footer','title') if r[metric]<(3.0 if metric=='icon' else 4.5)]
    print(json.dumps({'rows':data,'failures':fails},indent=2));sys.exit(bool(fails))

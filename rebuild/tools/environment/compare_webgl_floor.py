"""Matched native WebGL fixture screenshot comparison.
The lower screen band is a fixed floor-dominant crop, not a segmented surface
mask or accessibility/photometric test. It measures RGB clipping and relative
linear sRGB luminance to support specific art calibration decisions.
"""
from pathlib import Path
import argparse
import json
import numpy as np
from PIL import Image

parser=argparse.ArgumentParser()
parser.add_argument("before",type=Path)
parser.add_argument("after",type=Path)
parser.add_argument("output",type=Path)
args=parser.parse_args()

def stats(path: Path):
    arr=np.asarray(Image.open(path).convert("RGB"))
    h,w,_=arr.shape
    y0=round(h*485/720)
    band=arr[y0:,:,:]
    srgb=band.astype(np.float64)/255.0
    linear=np.where(srgb<=.04045,srgb/12.92,((srgb+.055)/1.055)**2.4)
    lum=np.sum(linear*np.array([.2126,.7152,.0722]),axis=2)
    return {
        "size":[w,h],"crop":[0,y0,w,h],
        "median_linear_relative_luminance":round(float(np.median(lum)),6),
        "p95_linear_relative_luminance":round(float(np.quantile(lum,.95)),6),
        "percent_pixels_any_rgb_channel_ge_250":round(100*float(np.any(band>=250,axis=2).mean()),4),
        "median_srgb":np.median(band.reshape(-1,3),axis=0).round().astype(int).tolist(),
    }

names=["Iron City","Rust Desert","Frost Garden","The Deep","Edge of the Ship"]
rows=[]
for i,name in enumerate(names):
    file=f"sector_{i}_entry.png"
    rows.append({"sector":name,"before":stats(args.before/file),"after":stats(args.after/file)})
report={"scope":"Native Godot WebGL fixture matched entry camera, lower-screen floor-dominant band; relative display RGB only, not physical luminance or device benchmark","sectors":rows}
args.output.write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))

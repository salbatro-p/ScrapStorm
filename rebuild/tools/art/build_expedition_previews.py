"""Create only provenance-tracked previews from original rendered game scenes.
Input: QA cinematic PNG captures at 1280x720, one per sector. No external art.
Use a fixed crop excluding letterbox UI; the darker bottom ensures readable
game text regardless of the environment palette.
"""
from pathlib import Path
from PIL import Image, ImageOps
import sys
source=Path(sys.argv[1]); output=Path(sys.argv[2]);output.mkdir(parents=True,exist_ok=True)
count=int(sys.argv[3]) if len(sys.argv)>3 else 9
width=448 if count>8 else 560
for i in range(count):
    image=Image.open(source/f"{i:02}.png").convert("RGB")
    assert image.size==(1280,720)
    image=ImageOps.fit(image.crop((0,40,1280,609)),(width,280),centering=(.5,.44),method=Image.Resampling.LANCZOS)
    pixels=image.load()
    for y in range(image.height):
        t=y/(image.height-1)
        # Preserve the distinct world across the top; the text rows receive a
        # dark, consistent backing even on bright scenes.
        base_alpha=.40+.47*max(0,min(1,(t-.13)/.45))
        for x in range(image.width):
            p=pixels[x,y]
            # A local, feathered dark scrim behind number and icon.
            corner=max(0,1-min(x,image.width-1-x)/145)
            top=max(0,1-y/105)
            alpha=max(base_alpha,.40+.49*min(1,corner*1.8)*min(1,top*1.7))
            pixels[x,y]=tuple(round((1-alpha)*c+alpha*b) for c,b in zip(p,(10,21,28)))
    image.save(output/f"sector_{i+1:02}.jpg",quality=89,optimize=True)

"""Fixed matching actual render ROI, not semantic segmentation."""
from PIL import Image
import numpy as np,sys,json
from pathlib import Path
d=Path(sys.argv[1]);res={}
for side in ('front','rear'):
 for v in ('f','g'):
  im=np.asarray(Image.open(d/f'captures-game-{v}'/f'inspection_{side}.png').convert('RGB'))/255.
  y=im[260:324,608:670]@np.array([.2126,.7152,.0722]);res[f'{side}_{v}']={'mean_srgb_luminance':float(y.mean()),'fraction_below_0_1':float(np.mean(y<.1))}
print(json.dumps({'roi_xyxy':[608,260,670,324],'values':res},indent=2))

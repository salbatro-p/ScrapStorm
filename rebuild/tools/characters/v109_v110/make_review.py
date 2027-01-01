"""Comparison of actual model renders only, no card art."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import json,hashlib
P=Path(__file__).parent
baseline=P.parent/'scrap-v106';imgs=[]
for tag,root,views in [('v106',baseline,['front','quarter','pose24']),('v109',P,['front','quarter','head','pose24']),('v110',P,['front','quarter','head','pose24'])]:
 for view in views:
  f=root/f'{tag}-{view}.png'
  if not f.exists():raise RuntimeError(f)
  im=Image.open(f)
  imgs.append({'variant':tag,'view':view,'filename':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'bytes':f.stat().st_size,'size':list(im.size),'prior_render_reused':tag=='v106'})
(P/'render-evidence.json').write_text(json.dumps({'actual_new_renders':8,'prior_actual_matched_renders_reused':3,'renders':imgs},indent=2))
out=Image.new('RGB',(3*240,3*340),(19,22,28));d=ImageDraw.Draw(out)
for i,(tag,root) in enumerate([('v106',baseline),('v109',P),('v110',P)]):
 for j,view in enumerate(['front','quarter','pose24']):
  im=Image.open(root/f'{tag}-{view}.png').convert('RGB');im.thumbnail((240,320));x=i*240;y=j*340
  out.paste(im,(x,y+19));d.text((x+7,y+3),tag.upper()+'  '+view,fill=(230,238,245))
out.save(P/'ScrapStorm-V106-V110-actual-comparison.jpg',quality=85,optimize=True)

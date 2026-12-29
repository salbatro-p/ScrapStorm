"""Independent Radiance RGBE decoder test, dimensions/HDR range/low-profile parity."""
from pathlib import Path
import hashlib,json,sys,numpy as np
root=Path(__file__).resolve().parents[2]
folder=root/'game/assets/environment/reforge_hdr'
def decode(p):
 with p.open('rb') as f:
  assert f.readline().startswith(b'#?RADIANCE'),p
  while f.readline().strip():pass
  h,w=map(int,f.readline().split()[1::2])
  pix=np.zeros((h,w,4),np.uint8)
  for y in range(h):
   assert bytes(f.read(4))==bytes([2,2,w>>8,w&255]),p
   for c in range(4):
    j=0
    while j<w:
     n=f.read(1);assert n,p;n=n[0]
     if n>128:
      count=n-128;value=f.read(1);assert value,p
      pix[y,j:j+count,c]=value[0];j+=count
     else:
      count=n;assert count>0,p
      row=f.read(count);assert len(row)==count,p
      pix[y,j:j+count,c]=np.frombuffer(row,np.uint8);j+=count
    assert j==w,p
  assert not f.read(),p
 exp=pix[:,:,3].astype(np.int32)-136
 rgb=pix[:,:,:3].astype(np.float32)*np.exp2(exp[...,None]).astype(np.float32)
 rgb[pix[:,:,3]==0]=0
 return rgb
records=[]
for path in sorted(folder.glob('*.hdr')):
 if path.stem.endswith('_performance'):continue
 low=path.with_name(path.stem+'_performance.hdr')
 a=decode(path);b=decode(low)
 assert a.shape[:2]==(1024,2048) if path.stem=='meridian_vault' else a.shape[:2]==(768,1536)
 assert b.shape[:2]==(512,1024)
 assert a.max()>1,b.max()>1
 assert b.max()>1
 assert np.isfinite(a).all() and np.isfinite(b).all()
 # Mean energy should survive area resampling within RGBE quantization tolerance.
 mean_error=float(np.abs(a.mean((0,1))-b.mean((0,1))).max()/max(a.mean(),.001))
 assert mean_error<.05,(path,mean_error)
 rec={'sector':path.stem,'high_dimensions':list(a.shape[:2][::-1]),'performance_dimensions':list(b.shape[:2][::-1]),'peak_high':float(a.max()),'peak_low':float(b.max()),'high_pixel_fraction_above_1':float((a.max(2)>1).mean()),'mean_radiance_relative_error':mean_error,'high_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'low_sha256':hashlib.sha256(low.read_bytes()).hexdigest()}
 records.append(rec);print(json.dumps(rec),flush=True)
assert len(records)==12 and len(set(r['high_sha256'] for r in records))==12
print('HDR_RADIANCE_GATE 12/12')

'''Derive low-cost HDR from the linear EXR (not a tonemapped PNG).'''
import bpy, numpy as np, pathlib, os
root=pathlib.Path(__file__).resolve().parents[2]
source=root/'tools/environment/reforge_hdri_sources'
dest=root/'game/assets/environment/reforge_hdr'
stage=os.environ.get('REFORGE_OPEN_OUTPUT','')
if stage:source=pathlib.Path(stage)/'sources';dest=pathlib.Path(stage)/'runtime'
def hdr_save(arr,path):
    # Radiance RGBE with full scanline RLE, preserve scene-linear values.
    a=np.maximum(arr,0).astype(np.float32);mx=a.max(axis=2);mant,exp=np.frexp(mx)
    factor=np.where(mx>1e-32,mant*256/np.maximum(mx,1e-32),0)
    pix=np.empty((*mx.shape,4),np.uint8);pix[:,:,:3]=np.clip(a*factor[:,:,None],0,255).astype(np.uint8);pix[:,:,3]=np.where(mx>1e-32,np.clip(exp+128,0,255),0).astype(np.uint8)
    h,w=mx.shape
    with open(path,'wb') as fh:
      fh.write(f'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\nEXPOSURE=1.000000\n\n-Y {h} +X {w}\n'.encode())
      for row in pix:
       fh.write(bytes([2,2,w>>8,w&255]))
       for ch in range(4):
        vals=row[:,ch];i=0
        while i<w:
         j=i+1
         while j<w and j-i<127 and vals[j]==vals[i]:j+=1
         if j-i>=4:fh.write(bytes([128+j-i,int(vals[i]) ]));i=j;continue
         start=i;i=j
         while i<w and i-start<128:
          j=i+1
          while j<w and j-i<127 and vals[j]==vals[i]:j+=1
          if j-i>=4 or j-start>128:break
          i=j
         chunk=vals[start:i];fh.write(bytes([len(chunk)]));fh.write(chunk.tobytes())

def resample(a,n,axis):
    a=np.moveaxis(a,axis,0)
    ratio=a.shape[0]/n
    out=np.zeros((n,*a.shape[1:]),dtype=np.float32)
    for i in range(n):
        l=i*ratio;r=(i+1)*ratio
        for j in range(int(l),min(a.shape[0],int(np.ceil(r)))):
            out[i]+=a[j]*max(0,min(r,j+1)-max(l,j))/ratio
    return np.moveaxis(out,0,axis)
for p in sorted(source.glob('*.exr')):
    img=bpy.data.images.load(str(p),check_existing=False)
    w,h=img.size
    a=np.array(img.pixels[:],np.float32).reshape(h,w,4)[::-1,:,:3]
    a=np.roll(a,w//2,axis=1)
    lo=resample(resample(a,1024,1),512,0)
    hdr_save(lo,dest/(p.stem+'_performance.hdr'))
    print(p.stem,lo.shape,float(lo.max()),float((lo.max(axis=2)>1).mean()),flush=True)
    bpy.data.images.remove(img)

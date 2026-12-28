"""Original silent starfield texture, no stock media."""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np,sys
rng=np.random.default_rng(61729);w,h=1024,512
y,x=np.mgrid[0:h,0:w];u=x/w;v=y/h
# Original subdued blue-violet nebula band, no identifiable astronomical image.
band=np.exp(-((v-(.48+.09*np.sin(5*u)))**2)/.018)*(.4+.6*np.sin(u*np.pi)**2)
noise=rng.random((h,w));noise_img=Image.fromarray(np.uint8(noise*255)).filter(ImageFilter.GaussianBlur(10))
blur=np.asarray(noise_img)/255
a=np.zeros((h,w,3),dtype=float);a[:,:,0]=5+band*(13+30*blur);a[:,:,1]=8+band*(16+28*blur);a[:,:,2]=20+band*(28+47*blur)
im=Image.fromarray(np.uint8(a));d=ImageDraw.Draw(im)
for i in range(570):
 px=int(rng.integers(0,w));py=int(rng.integers(0,h));intensity=int(rng.integers(70,230));tone=(intensity,intensity,min(255,intensity+20))
 if i%43==0:d.line((px-2,py,px+2,py),fill=(65,78,101));d.line((px,py-2,px,py+2),fill=(65,78,101));d.point((px,py),fill=(245,250,255))
 else:d.point((px,py),fill=tone)
im.save(sys.argv[1],optimize=True)

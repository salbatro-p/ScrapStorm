"""Original non-musical mechanical noise only. No melody or third-party audio."""
import numpy as np, wave, sys
from pathlib import Path
P=Path(sys.argv[1]);P.mkdir(parents=True,exist_ok=True);sr=22050
rng=np.random.default_rng(5812)
def noise(n,width):
 x=rng.normal(0,1,n+width);k=np.hanning(width);k/=k.sum();return np.convolve(x,k,'valid')[:n]
def write(name,x):
 peak=np.max(np.abs(x));x=x/max(1,peak)*.75
 with wave.open(str(P/(name+'.wav')),'wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32767).astype('<i2').tobytes())
def effect(name,tlen,shape):
 n=int(sr*tlen);t=np.arange(n)/sr;raw=noise(n,13)*.62+noise(n,77)*1.2;trans=noise(n,5)*.18
 env=shape(t,tlen)*np.minimum(1,t/.025)*np.minimum(1,(tlen-t)/.04)
 write(name,(raw+trans)*env)
effect("orison_warn",1.6,lambda t,l: .22+.75*(t/l)**2+.15*np.maximum(0,np.sin(2*np.pi*t*7))**3)
effect("orison_wave",2,lambda t,l: np.exp(-t*2.5)*(.9+.2*np.maximum(0,np.cos(t*12))))
for i in range(3):
 effect(f"step_10_{i}",.21+i*.014,lambda t,l: np.exp(-t*24)*2.6+np.exp(-((t-.085)/.025)**2)*.4)
# Quiet seamless low-pressure station equipment sound, no discrete tones.
n=sr*8;base=noise(n+sr,250)*1.8+noise(n+sr,55)*.38
x=base[:n].copy();fade=np.linspace(0,1,sr);x[:sr]=base[n:n+sr]*(1-fade)+x[:sr]*fade
write("ambient_10",x*.35)

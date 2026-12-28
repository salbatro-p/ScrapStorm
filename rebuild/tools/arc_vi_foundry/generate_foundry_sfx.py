"""Original non-musical mechanical event/ambience sounds for Iteration Foundry.
No downloaded or reconstructed music. Deterministic, generated PCM."""
from pathlib import Path
import numpy as np, wave, math, os
dst=Path(os.environ["FOUNDRY_AUDIO_OUT"]);dst.mkdir(parents=True,exist_ok=True)
sr=32000;rng=np.random.default_rng(6951)
def write(name,x):
 x=np.array(x);x=np.clip(x,-.95,.95)
 with wave.open(str(dst/(name+".wav")),'wb') as f:
  f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes((x*32767).astype("<i2").tobytes())
def smooth_noise(n,w=8):
 return np.convolve(rng.normal(0,1,n),np.ones(w)/w,mode='same')
def env(t,d):
 return np.minimum(1,t/.055)*np.minimum(1,(d-t)/.085)
def effect(name,d,kind):
 t=np.arange(int(sr*d))/sr;f=env(t,d)
 noise=smooth_noise(len(t),5)
 if kind=='warn':
  # 3 progressively stronger rattles, pulse of industrial actuator, not pitched melody.
  pulse=(.35+.65*(np.sin(2*np.pi*3*t)**10));x=(.28*noise+.10*np.sin(2*np.pi*(85*t+7*t*t)))*pulse*f
 elif kind=='sweep':
  x=(.42*noise+.13*np.sin(2*np.pi*(112*t+140*t*t)))*np.sin(np.pi*t/d)**1.2
 else:
  clicks=sum(np.exp(-np.maximum(0,t-k)*36)*(t>=k)*smooth_noise(len(t),4) for k in [.07,.21])
  x=(.45*clicks+.16*np.sin(2*np.pi*(96*t+90*t*t)))*f
 write(name,x)
effect('palimpsest_warn',1.55,'warn');effect('palimpsest_sweep',1.25,'sweep');effect('foldframe_lock',.4,'lock')
# Four-second machine bed loops at integral cycles; subtle noise envelope
# optional non-musical atmospheric sound only.
d=5.0;t=np.arange(int(sr*d))/sr
bed=.12*np.sin(2*np.pi*47*t)+.06*np.sin(2*np.pi*94*t)+.04*np.sin(2*np.pi*113*t)*(1+.20*np.sin(2*np.pi*.4*t))
write('ambient_9',bed)
for i in range(3):
 t=np.arange(int(sr*.25))/sr;decay=np.exp(-t*(18+2*i));x=(.35*smooth_noise(len(t),3)+.12*np.sin(2*np.pi*(120+i*9)*t))*decay*np.minimum(1,t/.008);write('step_9_%d'%i,x)

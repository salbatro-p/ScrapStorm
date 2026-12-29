"""Original, non-musical game SFX: deterministic noise/filtered transient synthesis."""
from pathlib import Path
import math, random, wave, struct
out=Path(__file__).resolve().parents[2]/"game"/"assets"/"audio"
rate=44100
for name,length in [("plasma",.48),("module_shift",.36)]:
 rng=random.Random(0x511 if name=="plasma" else 0x512)
 samples=[]; low=0.; phase=0.
 for i in range(int(rate*length)):
  t=i/rate; raw=rng.uniform(-1,1); low=.92*low+.08*raw
  if name=="plasma":
   phase+=2*math.pi*(110+520*math.exp(-t*11))/rate
   y=.44*math.sin(phase)*math.exp(-t*11)+.32*(raw-low)*math.exp(-t*40)+.30*low*math.exp(-t*6)
  else:
   # three servo-like clicks with a metallic sliding-noise envelope
   env=sum(math.exp(-(t-v)*65) for v in (.005,.105,.225) if t>=v)
   phase+=2*math.pi*(180+1900*t)/rate
   y=.16*math.sin(phase)*math.sin(math.pi*t/length)**2+.43*(raw-low)*env
  y*=min(1,t/.003,(length-t)/.018);samples.append(int(max(-.91,min(.91,y))*32767))
 with wave.open(str(out/(name+".wav")),"wb") as f:
  f.setparams((1,2,rate,0,"NONE","not compressed"));f.writeframes(struct.pack("<"+"h"*len(samples),*samples))

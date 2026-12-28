"""Generate four original, nonmusical mechanical enemy warning one-shots."""
import numpy as np, wave, hashlib, json, sys
from scipy.signal import butter,sosfilt
from pathlib import Path
dst=Path(sys.argv[1]);dst.mkdir(parents=True,exist_ok=True);sr=32000
rng=np.random.default_rng(770091)
def duration(t):return np.arange(round(t*sr))/sr
def band(t,lo,hi):
 w=sosfilt(butter(3,[lo,hi],btype='bandpass',fs=sr,output='sos'),rng.standard_normal(len(t)))
 return w/max(1e-8,np.std(w))
def burst(t,pos,decay,attack=.008):
 u=np.maximum(t-pos,0);return (t>=pos)*(1-np.exp(-u/attack))*np.exp(-u/decay)
def sweep(t,low,high):
 return np.sin(2*np.pi*(low*t+(high-low)*t*t/(2*t[-1])))
def write(name,t,y):
 fade=np.clip(t/.008,0,1)*np.clip((t[-1]-t)/.035,0,1)
 y=y*fade; y=np.tanh(y*.7);rms=np.sqrt(np.mean(y*y));y*=min(.72/max(abs(y)),.20/max(rms,1e-6))
 p=dst/f'attack_warn_{name}.wav'
 with wave.open(str(p),'wb') as f:
  f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes(np.round(y*32767).astype('<i2').tobytes())
 return {'style':name,'duration_s':len(t)/sr,'peak':float(max(abs(y))),'rms':float(np.sqrt(np.mean(y*y))),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
rows=[]
# Melee: short double servo clack and rough metal flex, no sustained tonal bed.
t=duration(.38);y=(band(t,500,4300)*.55+band(t,100,640)*.28)*burst(t,.015,.04)+(.7*band(t,900,6000)+.18*band(t,160,750))*burst(t,.135,.09,.009);rows.append(write('melee',t,y))
# Pulse: accelerating electrical static; little low end, flutter speeds up.
t=duration(.53);env=(np.clip(t/.16,0,1))*(1-np.clip((t-.37)/.16,0,1));chop=.3+.7*np.maximum(0,sweep(t,9,38));y=env*(band(t,1200,5200)*.36*chop+band(t,400,2200)*.10)+band(t,1400,6200)*burst(t,.39,.04)*.55;rows.append(write('pulse',t,y))
# Charge: rough turbine bearing ramps on a wide hiss; two low mechanical catches.
t=duration(.56);env=np.clip(t/.28,0,1)*(1-np.clip((t-.44)/.12,0,1));y=env*(band(t,170,1150)*.48+band(t,2400,5200)*.13)*(.5+.5*np.abs(sweep(t,13,56)))+band(t,100,800)*(.34*burst(t,.05,.055)+.26*burst(t,.27,.08));rows.append(write('charge',t,y))
# Shock: deep compression pulses with distinct low rumbling texture.
t=duration(.56);y=(band(t,72,310)*.57+band(t,290,1000)*.22)*burst(t,.025,.10,.02)+(band(t,95,410)*.65+band(t,430,1500)*.10)*burst(t,.24,.12,.025);rows.append(write('shock',t,y))
manifest={'generator':'Original deterministic procedural mechanical sound effects, no samples or music','sample_rate':sr,'channels':1,'encoding':'PCM16','clips':rows}
(dst/'attack_warning_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n');print(json.dumps(manifest,indent=2))

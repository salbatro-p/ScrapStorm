"""Original non-musical sci-fi foley: distinct actor material impact families."""
import wave,pathlib,numpy as np,hashlib,json,sys
from scipy.signal import butter,sosfilt
RATE=24000
out=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else 'game/assets/audio');out.mkdir(parents=True,exist_ok=True)
manifest={}
def band(n,rng,lo,hi):
 return sosfilt(butter(2,[lo,hi],btype='bandpass',fs=RATE,output='sos'),rng.standard_normal(n))
def transient(t,f0,f1,decay):
 phase=2*np.pi*(f1*t+(f0-f1)*decay*(1-np.exp(-t/decay)))
 return np.sin(phase)*np.exp(-t/decay)
for family in ('heavy','light','spectral'):
 for variant in range(3):
  seed={'heavy':73231,'light':73251,'spectral':73271}[family]+variant
  rng=np.random.default_rng(seed);length={'heavy':.33,'light':.19,'spectral':.23}[family];t=np.arange(round(RATE*length))/RATE
  if family=='heavy':
   body=.77*transient(t,95+variant*5,42,.065)+.24*band(len(t),rng,95,900)*np.exp(-t/.032)
   ring=.16*sum(np.sin(2*np.pi*f*t)*np.exp(-t/d) for f,d in [(414+13*variant,.105),(771+19*variant,.061),(1277+17*variant,.04)])
   y=body+ring+.12*band(len(t),rng,1900,6500)*np.exp(-t/.012)
  elif family=='light':
   y=.40*transient(t,174+8*variant,70,.033)+.44*band(len(t),rng,380,4600)*np.exp(-t/.025)+.20*sum(np.sin(2*np.pi*f*t)*np.exp(-t/d) for f,d in [(950+31*variant,.038),(1713+47*variant,.021)])
  else:
   noise=band(len(t),rng,800,5200)*np.exp(-t/.065)
   y=.24*transient(t,220+variant*7,85,.042)+.30*noise+.14*sum(np.sin(2*np.pi*f*t)*np.exp(-t/d) for f,d in [(537+29*variant,.05),(1129+17*variant,.041),(2501+41*variant,.026)])
  # Short onset and tail fade, no looping tone or melody.
  env=np.minimum(1,t/.003)*np.minimum(1,(length-t)/.018)
  y=y*env;y-=y.mean();y*=.67/max(np.max(np.abs(y)),1e-9)
  pcm=np.int16(np.clip(y,-1,1)*32767);name=f'enemy_step_{family}_{variant}.wav';p=out/name
  with wave.open(str(p),'wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes(pcm.tobytes())
  manifest[name]={'seed':seed,'rate':RATE,'duration_s':length,'peak':float(np.max(np.abs(y))),'rms':float(np.sqrt(np.mean(y*y))),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
(out/'enemy_step_manifest.json').write_text(json.dumps(manifest,indent=2))
print(json.dumps(manifest,indent=2))

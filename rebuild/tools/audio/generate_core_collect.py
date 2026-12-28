"""Original sound effect: mechanical core chamber engaging. No music/samples."""
import numpy as np,wave,hashlib,json,sys
from scipy.signal import butter,sosfilt
from pathlib import Path
dst=Path(sys.argv[1]);sr=32000;t=np.arange(int(sr*.54))/sr;rng=np.random.default_rng(78032)
def band(a,b):
 x=sosfilt(butter(3,[a,b],btype='bandpass',fs=sr,output='sos'),rng.normal(0,1,len(t)))
 return x/np.std(x)
def hit(pos,decay,attack=.005):
 x=np.maximum(t-pos,0);return (t>=pos)*(1-np.exp(-x/attack))*np.exp(-x/decay)
# Two mechanical latches separated by a short pressure-release rush.
y=(.62*band(500,3800)+.15*band(90,500))*hit(.015,.045)
y+=(.52*band(650,5200)+.27*band(170,650))*hit(.142,.085)
y+=.22*band(1300,6800)*hit(.215,.105,.028)+.13*band(200,700)*hit(.215,.15,.018)
y*=np.minimum(1,t/.006)*np.clip((t[-1]-t)/.05,0,1);y=np.tanh(y*.85);y*=.72/np.max(abs(y))
p=dst/'core_collect.wav'
with wave.open(str(p),'wb') as f:
 f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes(np.round(y*32767).astype('<i2').tobytes())
m={'original':'Procedural nonmusical mechanical latch/pressure release','rate':sr,'samples':len(t),'peak':float(max(abs(y))),'rms':float(np.sqrt(np.mean(y*y))),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
(dst/'core_collect_manifest.json').write_text(json.dumps(m,indent=2)+'\n');print(m)

"""Original non-musical archive machinery warning and expanding-wave sound."""
from pathlib import Path
import wave,hashlib,json
import numpy as np
from scipy.signal import butter,sosfilt
RATE=32000; ROOT=Path(__file__).resolve().parents[1]/"game/assets/audio"
rng=np.random.default_rng(201428)
def band(n,a,b):
    y=sosfilt(butter(2,[a,b],btype='bandpass',fs=RATE,output='sos'),rng.standard_normal(n));return y/max(1e-9,np.std(y))
def write(name,y):
    y=y-y.mean();y[:384]*=np.linspace(0,1,384);y[-1440:]*=np.linspace(1,0,1440);y*=.57/np.max(np.abs(y))
    pcm=np.rint(y*32767).astype('<i2');pcm[0]=pcm[-1]=0
    path=ROOT/(name+'.wav')
    with wave.open(str(path),'wb') as f:
        f.setparams((1,2,RATE,len(pcm),'NONE','not compressed'));f.writeframes(pcm.tobytes())
    return {'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'samples':len(pcm),'duration_s':len(pcm)/RATE,'sample_rate':RATE,'peak_dbfs':float(20*np.log10(np.max(np.abs(y)))),'clipped':int((np.abs(pcm.astype(int))>=32767).sum()),'endpoints':[int(pcm[0]),int(pcm[-1])]}
# Scraping pawl, optical motor and rising air. No melody or external recordings.
t=np.arange(round(RATE*1.52))/RATE;n=len(t);x=t/1.52
low=band(n,60,240);mid=band(n,360,2800);high=band(n,2800,9000)
rattle=(np.maximum(0,np.sin(2*np.pi*(9*t+8*t*t)))**4)*(.10+.75*x)
warning=(.24*low+.29*mid)*x**.7+(.23*mid+.14*high)*rattle
for trigger in [.07,.43,.88,1.16]:
    d=np.maximum(0,t-trigger);warning+=(t>=trigger)*np.exp(-d*25)*(.15*mid+.18*high)
t=np.arange(round(RATE*1.75))/RATE;n=len(t);x=t/1.75
low=band(n,30,185);mid=band(n,190,1700);high=band(n,1600,10500)
slow=np.sin(np.pi*x)**.38
waveform=(.49*low+.25*mid)*slow+(.36*high+.18*mid)*np.exp(-t*25)+.13*high*slow
r={'meridian_warning':write('meridian_warning',warning),'meridian_ringwave':write('meridian_ringwave',waveform)}
(ROOT/'cartographer_sfx_manifest.json').write_text(json.dumps(r,indent=2)+'\n');print(json.dumps(r))

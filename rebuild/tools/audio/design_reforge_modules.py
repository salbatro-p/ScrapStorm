"""Original deterministic non-musical industrial SFX: no sampled/protected media."""
import hashlib, json, wave
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[2]/'game/assets/audio'
SR=32000
manifest={}
def band(n,lo,hi,seed):
    rng=np.random.default_rng(seed)
    x=sosfilt(butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),rng.standard_normal(n))
    return x/max(np.std(x),1e-8)
def onset(t,s,a=.003,k=18):
    d=np.maximum(t-s,0)
    return (t>=s)*np.minimum(d/a,1)*np.exp(-k*d)
def sweep(t,base,slope):
    return np.sin(2*np.pi*(base*t+slope*t*t*.5))
def render(name,duration,design,peak=-6):
    t=np.arange(round(SR*duration))/SR
    n=len(t);low=band(n,55,310,17);mid=band(n,300,2800,21);high=band(n,1800,10500,37)
    y=design(t,low,mid,high);y-=np.mean(y)
    y[:128]*=np.linspace(0,1,128);y[-960:]*=np.linspace(1,0,960)
    y*=10**(peak/20)/max(np.max(np.abs(y)),1e-9)
    pcm=np.round(np.clip(y,-1,1)*32767).astype('<i2');pcm[0]=pcm[-1]=0
    file=ROOT/(name+'.wav')
    with wave.open(str(file),'wb') as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(SR);f.writeframes(pcm.tobytes())
    manifest[name]={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'duration':len(t)/SR,'sample_rate':SR,'peak_dbfs':float(20*np.log10(np.max(np.abs(y)))),'rms_dbfs':float(20*np.log10(np.sqrt(np.mean(y*y)))),'clipped':int(np.sum(np.abs(pcm.astype('i4'))>=32767)),'boundary':[int(pcm[0]),int(pcm[-1])]}
# A dry contactor followed by a rough stalled servo, deliberately not a melody.
render('servo_jam',.56,lambda t,l,m,h:
    .42*h*onset(t,.0,k=70)+.65*m*onset(t,.055,k=26)+
    .37*sweep(t,212,-145)*onset(t,.045,k=7)*(0.6+.4*np.sin(2*np.pi*38*t))+
    .24*l*onset(t,.19,k=12)+.24*h*onset(t,.295,k=65))
# A distinct capacitor snap, bass recoil and dielectric hiss; links are shorter.
render('cascade_charge',.47,lambda t,l,m,h:
    .38*sweep(t,260,-410)*onset(t,.0,k=10)+.63*h*onset(t,.035,k=42)+
    .68*m*onset(t,.05,k=18)*(0.5+.5*np.sin(2*np.pi*83*t))+.4*l*onset(t,.065,k=13),-4.5)
render('cascade_link',.24,lambda t,l,m,h:
    .52*h*onset(t,.005,k=50)+.72*m*onset(t,.01,k=27)+.20*sweep(t,1110,-2100)*onset(t,.012,k=22)+.24*l*onset(t,.02,k=24),-7.0)
(ROOT/'reforge_module_audio_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
assert all(row['clipped']==0 and row['boundary']==[0,0] for row in manifest.values())
print(json.dumps(manifest,indent=2))

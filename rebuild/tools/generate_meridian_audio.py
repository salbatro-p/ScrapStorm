"""Original non-musical audio: optical actuator, ceramic footfalls, archive ambience."""
import hashlib,json,wave
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
ROOT=Path(__file__).resolve().parents[1]/"game/assets/audio"
rng=np.random.default_rng(470129)
REPORT={}
def band(n,lo,hi,sr):
    a=sosfilt(butter(2,[lo,hi],btype="bandpass",fs=sr,output="sos"),rng.standard_normal(n))
    return a/max(1e-8,np.std(a))
def out(name,a,sr,peak,loop=False):
    a=a-a.mean()
    if not loop:
        a[:int(.008*sr)]*=np.linspace(0,1,int(.008*sr))
        a[-int(.024*sr):]*=np.linspace(1,0,int(.024*sr))
    a*=peak/max(1e-9,np.max(np.abs(a)))
    pcm=np.rint(np.clip(a,-1,1)*32767).astype("<i2")
    if not loop:pcm[0]=pcm[-1]=0
    path=ROOT/(name+".wav")
    with wave.open(str(path),"wb") as f:f.setparams((1,2,sr,len(pcm),"NONE","not compressed"));f.writeframes(pcm.tobytes())
    REPORT[name]={"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"duration":len(pcm)/sr,"sample_rate":sr,"peak_dbfs":20*np.log10(np.max(np.abs(a))),"clipped":int((np.abs(pcm.astype(int))>=32767).sum()),"boundary_step":float(abs(int(pcm[0])-int(pcm[-1])))/32768,"loop":loop}
sr=32000
t=np.arange(round(sr*.59))/sr;n=len(t)
low,mid,high=band(n,80,360,sr),band(n,550,3200,sr),band(n,2200,9500,sr)
def hit(start,decay):
    d=np.maximum(0,t-start)
    return (t>=start)*np.minimum(1,d/.004)*np.exp(-d*decay)
actuator=(.22*low+.32*mid)*np.sin(np.pi*t/.59)**.65+(mid*.22+high*.35)*sum(hit(a,22) for a in [.025,.14,.26,.42])+high*.26*hit(.48,30)
out("prism",actuator,sr,.52)
for i in range(3):
    t=np.arange(int(sr*(.20+.025*i)))/sr;n=len(t)
    low,mid,high=band(n,55,280,sr),band(n,380,2300,sr),band(n,2600,10000,sr)
    step=(.55*low+.28*mid)*np.exp(-t*29)+.30*high*np.exp(-t*(39+i*4))+.12*mid*(t>.034)*np.exp(-np.maximum(0,t-.034)*25)
    out(f"step_7_{i}",step,sr,.235)
sr=24000;N=sr*6;t=np.arange(N)/sr;f=np.fft.rfftfreq(N,1/sr)
def periodic(lo,hi):
    z=rng.normal(size=len(f))+1j*rng.normal(size=len(f))
    z[(f<lo)|(f>hi)]=0
    result=np.fft.irfft(z,n=N)
    return result/max(1e-8,np.std(result))
a=.13*periodic(30,185)+.038*periodic(270,1700)*(.75+.25*np.sin(2*np.pi*t/6))+.014*periodic(2100,6000)
# Slow machinery hum only, not a musical theme.
a+=.06*np.sin(2*np.pi*37*t)+.025*np.sin(2*np.pi*74*t)
out("ambient_7",a,sr,.25,True)
(ROOT/"meridian_audio_manifest.json").write_text(json.dumps(REPORT,indent=2)+"\n")
print(json.dumps(REPORT,indent=2))

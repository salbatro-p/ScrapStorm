"""Original nonmusical mechanical communications cues; deterministic noise synthesis."""
import argparse,hashlib,json,wave
from pathlib import Path
import numpy as np
from scipy import signal
SR=48000
DURATION=4.55
N=round(SR*DURATION)
t=np.arange(N)/SR
def band(rng,low,high):
    return signal.sosfilt(signal.butter(3,[low,high],btype='bandpass',fs=SR,output='sos'),rng.standard_normal(N))
def normalize(x):
    return x/(np.sqrt(np.mean(x*x))+1e-8)
def envelope(a,b,decay):
    u=t-a
    return np.where(u>=0, (1-np.exp(-np.maximum(u,0)/max(.002,b)))*np.exp(-np.maximum(u,0)/decay),0)
def make(quiet,seed):
    rng=np.random.default_rng(seed)
    low=normalize(band(rng,70,240))
    mid=normalize(band(rng,260,1300))
    hiss=normalize(band(rng,1600,5800))
    long=np.clip((1-np.exp(-t/.31))*np.minimum(1,(DURATION-t)/.68),0,1)
    x=(.11*low+.055*mid+.021*hiss)*long*(.73 if quiet else 1.0)
    # Uneven transient timings and noise layers, no musical pitch or rhythm.
    times=[.63,3.08] if quiet else [.29,.83,1.41,1.78,2.49,3.12,3.81]
    left=x.copy();right=x.copy()
    for i,at in enumerate(times):
        burst=(normalize(band(rng,420 if quiet else 750,2500 if quiet else 7100))*.14+normalize(band(rng,120,360))*.07)*envelope(at,.014 if quiet else .006,.20 if quiet else .11)
        pan=float(rng.uniform(-.22,.22)) if not quiet else 0.
        left+=burst*(1-pan);right+=burst*(1+pan)
    side=normalize(band(rng,500,1800))*.012*long
    stereo=np.column_stack((left+side,right-side))
    fade=np.minimum(np.clip(t/.035,0,1),np.clip((DURATION-t)/.35,0,1))[:,None]
    stereo=np.tanh(stereo)*fade
    target=.40 if quiet else .58
    stereo*=target/max(np.max(np.abs(stereo)),1e-8)
    return stereo
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output',type=Path,default=Path(__file__).resolve().parents[2]/'game/assets/audio')
args=parser.parse_args();args.output.mkdir(parents=True,exist_ok=True)
for quiet,name,seed in [(False,'orison_reply_public',93231),(True,'orison_reply_quiet',93232)]:
    d=make(quiet,seed);p=args.output/(name+'.wav')
    with wave.open(str(p),'wb') as f:
        f.setnchannels(2);f.setsampwidth(2);f.setframerate(SR);f.writeframes(np.round(d*32767).astype('<i2').tobytes())
    print(json.dumps({'file':p.name,'seconds':len(d)/SR,'peak':float(np.max(np.abs(d))),'rms':float(np.sqrt(np.mean(d*d))),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}))

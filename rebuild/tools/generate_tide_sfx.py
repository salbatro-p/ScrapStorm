"""Original non-musical Tide Warden cue synthesis. Two deterministic one-shots.
No samples, melodies, musical pitch sequences, or external source recordings.
"""
from pathlib import Path
import hashlib, json, wave
import numpy as np
from scipy.signal import butter, sosfilt
RATE = 32000
ROOT = Path(__file__).resolve().parents[1] / "game/assets/audio"
rng = np.random.default_rng(834409)
def band(n, lo, hi):
    y=sosfilt(butter(2, [lo,hi], fs=RATE, btype="bandpass", output="sos"),rng.standard_normal(n))
    return y/max(1e-9,np.std(y))
def save(name,y):
    y -= y.mean()
    y[:int(.012*RATE)] *= np.linspace(0,1,int(.012*RATE))
    y[-int(.045*RATE):] *= np.linspace(1,0,int(.045*RATE))
    y *= .62/np.max(np.abs(y))
    pcm=np.rint(y*32767).astype("<i2");pcm[0]=pcm[-1]=0
    p=ROOT/(name+".wav")
    with wave.open(str(p),"wb") as f:
        f.setparams((1,2,RATE,len(pcm),"NONE","not compressed"))
        f.writeframes(pcm.tobytes())
    return {"sha256":hashlib.sha256(p.read_bytes()).hexdigest(),"duration":len(pcm)/RATE,"sample_rate":RATE,"peak_dbfs":20*np.log10(np.max(np.abs(y))),"rms_dbfs":20*np.log10(np.sqrt(np.mean(y*y))),"clipped_samples":int((np.abs(pcm.astype("int32"))>=32767).sum()),"boundary_step":int(pcm[-1])-int(pcm[0]),"bytes":p.stat().st_size}
def warning():
    t=np.arange(round(1.48*RATE))/RATE;x=t/1.48;n=len(t)
    low,mid,high=band(n,45,230),band(n,390,1500),band(n,1800,6400)
    # Ragged increasing hydraulic pressure + chatter, not musical pitches.
    jitter=sosfilt(butter(2,13,fs=RATE,output="sos"),rng.standard_normal(n))
    phase=2*np.pi*np.cumsum(14+30*x+9*jitter)/RATE
    pressure=(.24*low+.36*mid+.14*high)*(x**.72+.11)
    rattle=(.24*mid+.17*high)*np.maximum(0,np.sin(phase))**2*(.2+.8*x)
    return (pressure+rattle)*np.minimum(1,x/.11)
def sweep():
    t=np.arange(round(1.05*RATE))/RATE;x=t/1.05;n=len(t)
    low,mid,high=band(n,38,170),band(n,160,2500),band(n,2300,10500)
    phase=2*np.pi*np.cumsum(31+21*x)/RATE
    body=(.24*low+.45*mid+.32*high)*(.76+.24*np.sin(phase))*np.sin(np.pi*x)**.40
    crack=(.4*high+.2*mid)*np.exp(-t*32)
    tail=(.25*mid+.12*high)*np.exp(-np.maximum(0,x-.81)*18)*(x>.81)
    return body+crack+tail
report={"tide_charge":save("tide_charge",warning()),"tide_sweep":save("tide_sweep",sweep())}
(ROOT/"tide_sfx_manifest.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))

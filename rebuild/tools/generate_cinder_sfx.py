from pathlib import Path
import wave,sys
import numpy as np
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
rate=24000;rng=np.random.default_rng(1205)
def write(name,x):
    x=x/max(1.0,np.max(np.abs(x))/.86)
    with wave.open(str(out/(name+'.wav')),'wb') as w:w.setparams((1,2,rate,0,'NONE','not compressed'));w.writeframes(np.int16(np.clip(x,-1,1)*32767).tobytes())
def synth(duration,parts):
    t=np.arange(int(rate*duration))/rate;x=np.zeros_like(t)
    for start,decay,freq,amp in parts:
        dt=np.maximum(t-start,0);mask=t>=start
        x+=mask*amp*np.exp(-dt*decay)*(np.sin(2*np.pi*freq*dt)+.24*rng.normal(0,1,len(t)))
    return x
write('anchor',synth(.68,[(0,18,103,.43),(.105,22,467,.30),(.18,14,179,.32),(.34,24,715,.16)]))
write('gyre_warning',synth(1.5,[(0,5,85,.42),(.42,5,108,.38),(.88,5,129,.43),(1.18,12,219,.24)]))
write('gyre_piston',synth(.68,[(0,14,65,.78),(.04,17,172,.42),(.11,25,640,.19)]))

# Original looped machinery noise, and short surface-specific footfalls.
t=np.arange(rate*6)/rate
rng=np.random.default_rng(8058)
machine=.06*np.sin(2*np.pi*47*t)+.025*np.sin(2*np.pi*94*t)+.014*np.sin(2*np.pi*141*t)
noise=rng.normal(0,1,t.size);f=np.fft.rfftfreq(t.size,1/rate)
machine+=.045*np.fft.irfft(np.fft.rfft(noise)*np.exp(-(f/400)**2),n=t.size)
write("ambient_8",machine)
for i in range(3):
    t=np.arange(int(rate*.25))/rate;n=rng.normal(0,1,t.size)
    data=.16*n*np.exp(-t*(35+i*3))+.28*np.sin(2*np.pi*(115+i*22)*t)*np.exp(-t*25)
    write(f"step_8_{i}",data)

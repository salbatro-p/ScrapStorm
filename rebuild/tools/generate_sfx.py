"""Deterministic, original non-musical game sound effects; no source recordings."""
import math, random, wave, struct
from pathlib import Path
ROOT=Path(__file__).resolve().parent.parent/'game'/'assets'/'audio'
ROOT.mkdir(parents=True,exist_ok=True)
RATE=24000
def make(name,duration,design):
    rng=random.Random(name); samples=[];prev=0
    for i in range(round(RATE*duration)):
        t=i/RATE;x=t/duration
        noise=rng.uniform(-1,1);prev=prev*.82+noise*.18
        value=design(t,x,noise,prev)*(min(t/.006,1))*(min((duration-t)/.03,1))
        samples.append(int(max(-1,min(1,value))*30000))
    with wave.open(str(ROOT/(name+'.wav')),'wb') as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes(struct.pack('<'+'h'*len(samples),*samples))
def osc(f,t):return math.sin(2*math.pi*f*t)
make('arc',.28,lambda t,x,n,p:math.exp(-x*6)*(.62*osc(780-850*t,t)+.18*n+.22*osc(240,t)))
make('impact',.37,lambda t,x,n,p:math.exp(-x*6)*(.7*p+.47*osc(88-78*x,t)+.13*n))
make('pulse',.65,lambda t,x,n,p:math.exp(-x*3)*(.55*osc(112-65*x,t)+.18*osc(237-170*x,t)+.38*p))
make('magnet',.52,lambda t,x,n,p:math.sin(math.pi*x)*(.42*osc(180+410*x,t)+.17*osc(720+520*x,t)+.09*n))
make('shield',.5,lambda t,x,n,p:math.exp(-x*3)*(.39*osc(340-100*x,t)+.23*osc(790,t)+.14*p))
make('relay',.65,lambda t,x,n,p:math.sin(math.pi*x)*(.30*osc(440+200*x,t)+.17*osc(670+210*x,t)+.08*n))
make('collect',.23,lambda t,x,n,p:math.exp(-x*4)*(.4*osc(900+400*x,t)+.15*osc(1480,t)))
make('warning',.42,lambda t,x,n,p:math.exp(-x*2)*(.35*osc(125-35*x,t)+.25*osc(56,t)+.12*p))
make('meteor',1.2,lambda t,x,n,p:math.exp(-x*3)*(.48*p+.35*osc(46+70*math.exp(-x*8),t)+.13*n))
make('radio',.24,lambda t,x,n,p:math.exp(-x*3)*(.18*n+.18*p+.12*osc(660,t))*(.6+.4*osc(31,t)))
# Quiet machinery/environment Foley loops: noise with slow non-melodic motor oscillation.
for i,(f1,f2,noise) in enumerate([(43,79,.22),(37,63,.39),(51,103,.17),(29,48,.32),(34,55,.12)]):
    make('ambient_'+str(i),5.0,lambda t,x,n,p,f1=f1,f2=f2,noise=noise:(.15*osc(f1,t)+.07*osc(f2,t)+noise*p)*(.82+.18*osc(.4,t)))

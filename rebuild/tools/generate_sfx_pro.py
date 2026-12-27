"""Original non-musical procedural sound design for ScrapStorm.
Deterministic isolated synthesis, no downloaded recordings or melodies.
All one-shots end at zero; ambience is periodic, without a fade-gap.
"""
import hashlib,json,wave
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
ROOT=Path(__file__).resolve().parent.parent/'game'/'assets'/'audio'
ROOT.mkdir(parents=True,exist_ok=True)
SR=32000
TAU=np.pi*2
REPORT={}
def rng_for(name):return np.random.default_rng(int.from_bytes(hashlib.sha256(name.encode()).digest()[:8],'big'))
def noise(rng,n,lo=100,hi=8500,sr=SR):
    x=rng.standard_normal(n)
    sos=butter(2,[lo,min(hi,sr*.47)],btype='bandpass',fs=sr,output='sos')
    y=sosfilt(sos,x);return y/max(1e-8,np.std(y))
def osc(f,t,sr=SR):
    if np.ndim(f):return np.sin(TAU*np.cumsum(f)/sr)
    return np.sin(TAU*f*t)
def decay(t,k):return np.exp(-k*t)
def onset(t,start,attack=.006,fall=10):
    q=np.maximum(0,t-start)
    return (t>=start)*np.minimum(1,q/max(1e-5,attack))*np.exp(-fall*q)
def wav(name,y,rate,peak_db=-4,loop=False):
    y=np.asarray(y,dtype=np.float64);y-=np.mean(y)
    if not loop:
        ramp=min(len(y)//2,round(rate*.009))
        y[:ramp]*=np.linspace(0,1,ramp)
        tail=min(len(y)//2,round(rate*.035));y[-tail:]*=np.linspace(1,0,tail)
    peak=float(np.max(np.abs(y)))
    y=y*(10**(peak_db/20)/max(1e-8,peak))
    pcm=np.round(np.clip(y,-1,1)*32767).astype('<i2')
    if not loop:pcm[0]=pcm[-1]=0
    file=ROOT/(name+'.wav')
    with wave.open(str(file),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes(pcm.tobytes())
    jump=float(abs(int(pcm[0])-int(pcm[-1])))/32768
    REPORT[name]={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'duration_s':round(len(y)/rate,4),'sample_rate':rate,'peak_dbfs':round(20*np.log10(max(1e-9,np.max(np.abs(y)))),3),'rms_dbfs':round(20*np.log10(max(1e-9,np.sqrt(np.mean(y*y)))),3),'clipped_samples':int((np.abs(pcm.astype('int32'))>=32767).sum()),'boundary_step':round(jump,8),'loop':loop,'bytes':file.stat().st_size}
def one(name,duration,design,db=-4):
    t=np.arange(round(SR*duration))/SR;r=rng_for(name);n=len(t)
    low=noise(r,n,45,300);mid=noise(r,n,280,3500);high=noise(r,n,1700,10500)
    wav(name,design(t,t/duration,low,mid,high),SR,db)
# Capacitor crack, not a single generic sine wave.
one('arc',.34,lambda t,x,l,m,h:
    .50*h*decay(t,38)+.42*osc(1850*np.exp(-t*8)+170,t)*decay(t,17)+.24*m*decay(t,12)*(0.67+.33*osc(47,t))+.26*osc(210*np.exp(-t*10)+65,t)*decay(t,15),-3.8)
for variant in range(3):
    suffix='' if variant==0 else '_'+str(variant)
    freqs=[(173,431,907),(212,514,1103),(147,366,761)][variant]
    def impact(t,x,l,m,h,fr=freqs):
        return .50*l*decay(t,20)+.43*m*decay(t,33)+.23*h*decay(t,52)+sum(.23/(i+1)*osc(f,t)*decay(t,12+4*i) for i,f in enumerate(fr))
    one('impact'+suffix,.29+variant*.025,impact,-6)
one('guard',.32,lambda t,x,l,m,h:.30*h*decay(t,30)+.42*osc(1180*np.exp(-6*t)+380,t)*decay(t,14)+.24*osc(619,t)*decay(t,6)+.13*m*decay(t,18),-6)
one('pulse',.76,lambda t,x,l,m,h:.62*osc(90*np.exp(-t*5)+43,t)*decay(t,5)+.30*l*decay(t,4)+.25*m*decay(t,7)+.18*h*decay(t,17)+.15*osc(210*np.exp(-t*4)+80,t)*decay(t,6),-3.5)
one('magnet',.74,lambda t,x,l,m,h:(.32*osc(112+580*x*x,t)+.23*osc(260+900*x,t)+.17*m+.12*h)*(np.sin(np.pi*x)**1.1)*(0.62+.38*osc(21+38*x,t)),-5.5)
one('shield',.61,lambda t,x,l,m,h:.26*m*decay(t,8)+.26*osc(480+1600*x,t)*decay(t,6)+.20*osc(1030,t+0.0005*osc(17,t))*decay(t,3)+.20*h*onset(t,.035,.01,11),-6)
one('slow',.90,lambda t,x,l,m,h:.22*osc(550*np.exp(-2.3*x)+75,t)*decay(t,3)+.20*l*decay(t,3)+sum((.20*h+.14*osc(1170,t))*onset(t,a,.002,45) for a in [0,.08,.21,.43,.70]),-7)
one('meteor',1.28,lambda t,x,l,m,h:.60*l*decay(t,3.5)+.37*osc(140*np.exp(-t*5)+32,t)*decay(t,3.2)+.29*m*decay(t,5)+.20*h*decay(t,18)+.17*osc(440*np.exp(-t*2)+85,t)*decay(t,7),-3)
one('shatter',.76,lambda t,x,l,m,h:.32*l*decay(t,6)+sum((.30*m+.15*h+.18*osc(f,t))*onset(t,start,.002,14+i*3) for i,(start,f) in enumerate([(0,195),(.055,321),(.11,581),(.22,236),(.37,763)])),-6)
one('relay',.58,lambda t,x,l,m,h:(.24*osc(430+200*x,t)+.16*osc(770+330*x,t)+.12*m)*np.sin(np.pi*x)+.17*h*onset(t,.41,.003,24),-8)
one('collect',.21,lambda t,x,l,m,h:.35*osc(840+420*x,t)*decay(t,20)+.12*h*decay(t,25),-10)
one('warning',.43,lambda t,x,l,m,h:.40*osc(100*np.exp(-t*6)+43,t)*decay(t,8)+.27*m*decay(t,13)+.17*l*decay(t,7),-7)
one('forge',1.2,lambda t,x,l,m,h:(.28*l+.16*m)*np.sin(np.pi*x)+sum((.22*m+.16*h+.13*osc(f,t))*onset(t,a,.007,13) for a,f in [(0.04,160),(.22,290),(.43,360),(.72,460),(.94,580)]),-7)
one('thread',1.08,lambda t,x,l,m,h:(.22*m+.13*h+.20*osc(220+340*x*x,t)+.14*osc(670-330*x,t))*(np.sin(np.pi*x)**.85)*(.72+.28*osc(18+10*x,t)),-8)
one('radio',.25,lambda t,x,l,m,h:(.22*m+.10*h+.13*osc(660,t))*(.65+.35*osc(35,t))*decay(t,5),-12)
for sector in range(7):
    for v in range(3):
        name=f'step_{sector}_{v}';dur=.19+.025*v
        def step(t,x,l,m,h,s=sector,v=v):
            heel=.60*l*decay(t,36)+.30*osc(90+12*v,t)*decay(t,24)
            cloth=.08*m*onset(t,.06,.005,20)
            if s==0:return heel+.31*m*decay(t,44)+.16*osc(530+70*v,t)*decay(t,25)+cloth
            if s==1:return heel*.7+.42*h*decay(t,18)*(0.75+.25*osc(53,t))+cloth
            if s==2:return heel*.54+.37*h*decay(t,22)+.12*osc(980+77*v,t)*decay(t,20)+cloth
            if s==3:return heel*.72+.24*l*onset(t,.035,.02,24)+.30*m*decay(t,17)+cloth
            if s==6:return heel*.82+.21*m*decay(t,21)+.16*h*onset(t,.04,.008,15)+cloth
            if s==5:return heel*.55+.40*h*decay(t,24)+.26*m*onset(t,.044,.004,32)+cloth
            return heel+.20*m*decay(t,38)+.19*osc(350+24*v,t)*decay(t,27)+cloth
        one(name,dur,step,-13)
# Periodic, non-musical machine ambience generated in the Fourier domain.
RATE_AMB=24000;DUR=6;N=RATE_AMB*DUR;t=np.arange(N)/RATE_AMB;f=np.fft.rfftfreq(N,1/RATE_AMB)
def periodic_band(r,lo,hi):
    spectrum=r.standard_normal(len(f))+1j*r.standard_normal(len(f))
    w=np.exp(-.5*((f-max(lo,hi*.55))/max(hi*.33,10))**2)
    w[f<lo]=0;w[f>hi]=0;spectrum*=w;spectrum[0]=0
    y=np.fft.irfft(spectrum,n=N);return y/max(1e-8,np.std(y))
for sector in range(7):
    name=f'ambient_{sector}';r=rng_for(name)
    under=periodic_band(r,20,220);grain=periodic_band(r,180,1500);air=periodic_band(r,500,3800)
    speed=[42,37,52,29,34,31,33][sector];mod=[1,2,1,3,1,2,2][sector]/DUR
    motor=.17*np.sin(TAU*speed*t)+.055*np.sin(TAU*(speed*2)*t)+.045*np.sin(TAU*(speed*3)*t)
    if sector==0:y=motor+.11*under+.035*grain*(.6+.4*np.sin(TAU*mod*t))
    elif sector==1:y=motor*.45+.125*under+.09*grain*(.63+.37*np.sin(TAU*mod*t))+.018*air
    elif sector==2:y=motor*.28+.075*under+.052*grain+.022*air*(.62+.38*np.sin(TAU*mod*t))
    elif sector==3:y=motor*.75+.155*under*(.65+.35*np.sin(TAU*mod*t))+.028*grain
    elif sector==6:y=.14*under*(.72+.28*np.sin(TAU*mod*t))+.075*grain+.045*air*(.66+.34*np.sin(TAU/DUR*t))+motor*.14
    elif sector==5:y=.19*under*(.72+.28*np.sin(TAU*mod*t))+.057*grain+.038*air*(.7+.3*np.sin(TAU/DUR*t))
    else:y=motor*.65+.09*under+.013*air+.018*np.sin(TAU*73*t)
    wav(name,y,RATE_AMB,-12,loop=True)
(ROOT/'audio_manifest_pro.json').write_text(json.dumps(REPORT,indent=2)+'\n')
print(json.dumps({'clips':len(REPORT),'bytes':sum(v['bytes'] for v in REPORT.values()),'clipped':sum(v['clipped_samples'] for v in REPORT.values()),'unique':len({v['sha256'] for v in REPORT.values()}),'loops':{k:v['boundary_step'] for k,v in REPORT.items() if v['loop']}},indent=2))

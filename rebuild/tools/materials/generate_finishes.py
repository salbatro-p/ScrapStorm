"""Original periodical material tiles for ScrapStorm.
No downloaded source texture, no ML dependency. RGB multiplier, positive-Y
tangent normal (OpenGL), linear roughness. All fields wrap at tile borders.
"""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image
N=256
Y,X=np.mgrid[:N,:N].astype(np.float32)/N
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/environment/finishes'
OUT.mkdir(parents=True,exist_ok=True)

def sigmoid(x,a,b): 
    q=np.clip((x-a)/(b-a),0,1)
    return q*q*(3-2*q)
def normalized(a):
    p=np.percentile(a,[2,98]);return np.clip((a-p[0])/max(1e-6,p[1]-p[0]),0,1)
def noise(rng,sx,sy):
    """Filter random field in Fourier space; domain intrinsically periodic."""
    src=rng.standard_normal((N,N))
    fy=np.fft.fftfreq(N)*N;fx=fy.copy()
    kernel=np.exp(-.5*((fx[None,:]/sx)**2+(fy[:,None]/sy)**2))
    return normalized(np.fft.ifft2(np.fft.fft2(src)*kernel).real)
def save(name,a):
    a=np.uint8(np.round(np.clip(a,0,1)*255))
    mode='RGB' if a.ndim==3 else 'L'
    path=OUT/name;Image.fromarray(a,mode=mode).save(path,optimize=True)
    return {'file':name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'min':int(a.min()),'max':int(a.max()),'mean':round(float(a.mean()),2)}
def positive_y_normal(h,strength):
    dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*.5*strength
    dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*.5*strength
    # Image rows grow downward; positive-Y OpenGL tangent is upward.
    n=np.stack((-dx,dy,np.ones_like(h)),axis=-1)
    n/=np.maximum(1e-6,np.linalg.norm(n,axis=-1,keepdims=True))
    return n*.5+.5

def generate(index,name):
    rng=np.random.default_rng(170181+index*1009)
    broad=noise(rng,3,3)
    fine=noise(rng,33,33)
    micro=noise(rng,90,90)
    streak=noise(rng,35,3.0)
    if index==0:
        # Painted steel. Rolled-grain streaks, scattered scuffs, oxide in the pores.
        scuff=sigmoid(noise(rng,9,27),.73,.94)*.8
        oxide=sigmoid(broad*.6+streak*.4,.70,.94)
        h=.45+.13*fine+.10*streak-.19*scuff-.10*oxide
        lum=.96+.015*fine-.08*scuff-.065*oxide-.035*streak
        tint=np.stack([lum,lum-.014*oxide,lum-.025*oxide],-1)
        rough=.83+.11*oxide+.045*scuff-.035*streak
        bump=4.8
    elif index==1:
        # Oxidized steel. Clustered deep pits with scraped surviving metal.
        rust=sigmoid(broad*.57+noise(rng,12,12)*.31+fine*.12,.42,.70)
        pits=sigmoid(fine,.60,.94)*rust
        h=.62-.30*rust-.17*pits+.12*micro
        lum=.99-.13*rust-.05*pits+.012*micro
        tint=np.stack([lum+.011*rust,lum-.035*rust,lum-.072*rust],-1)
        rough=.69+.27*rust+.025*pits
        bump=5.8
    elif index==2:
        # Cryogenic glaze. Large ice-stressed enamel, subtle branching cracks.
        f=np.abs(np.sin(2*np.pi*(X*5+Y*3+.12*broad)))
        g=np.abs(np.sin(2*np.pi*(X*2-Y*7+.09*noise(rng,6,6))))
        cracks=(1-sigmoid(np.minimum(f,g),.015,.10))*sigmoid(fine,.27,.72)
        frost=sigmoid(broad*.6+fine*.4,.56,.82)
        h=.45+.14*frost-.17*cracks+.04*micro
        lum=.985-.045*frost-.10*cracks+.008*fine
        tint=np.stack([lum-.024*frost,lum-.006*frost,lum+.009*frost],-1)
        rough=.56+.30*frost+.08*cracks
        bump=4.2
    elif index==3:
        # Pressure-deck alloy. Condensation run-off and salt-rich pits.
        run=sigmoid(streak*.74+broad*.26,.55,.85)
        pits=sigmoid(noise(rng,52,50),.75,.95)
        salt=sigmoid(noise(rng,8,13)*.64+fine*.36,.69,.89)
        h=.50+.12*salt-.16*pits-.12*run+.035*micro
        lum=.97-.085*run-.055*pits+.025*salt
        tint=np.stack([lum-.015*run,lum+.014*salt,lum+.008*salt],-1)
        rough=.69+.16*salt+.10*pits-.16*run
        bump=5.2
    elif index==4:
        # Thermal composite. Woven lattice with exposed ceramic scuffs.
        warp=.5+.5*np.cos(2*np.pi*(X*32+Y*16))
        weft=.5+.5*np.cos(2*np.pi*(X*16-Y*32))
        weave=(warp*weft)*.7+(.5+.5*np.cos(2*np.pi*(X*16+Y*16)))*.3
        abrasion=sigmoid(broad*.67+fine*.33,.66,.87)
        h=.44+.13*weave+.13*abrasion
        lum=.974-.049*weave-.056*abrasion+.012*micro
        tint=np.stack([lum+.01*abrasion,lum-.007*abrasion,lum-.017*abrasion],-1)
        rough=.65+.21*abrasion+.063*weave
        bump=3.7
    elif index==5:
        # Echolight basalt and mineral cake. Periodic layered veins and
        # granular weathered fracture; no sourced photographic texture.
        stratum=.5+.5*np.sin(2*np.pi*(X*5+Y*3+.13*broad))
        veins=1-sigmoid(np.abs(np.sin(2*np.pi*(X*2-Y*4+.16*noise(rng,7,8)))),.02,.10)
        pores=sigmoid(fine,.61,.91)
        h=.48+.17*stratum-.16*pores-.12*veins+.065*micro
        lum=.91+.06*stratum-.07*pores-.11*veins+.015*fine
        tint=np.stack([lum+.015*stratum,lum-.045*veins,lum+.025*veins],-1)
        rough=.78+.15*pores-.17*veins+.045*micro
        bump=5.5
    else:
        # Folded Harbor tide-stained masonry: oxidized marine seams, calcium
        # deposits, intermittent dark exposed aggregate. Original periodic tile.
        streaks=noise(rng,8,2)
        salt=sigmoid(broad*.62+streaks*.38,.51,.77)
        pits=sigmoid(fine*.65+micro*.35,.66,.91)
        erosion=sigmoid(noise(rng,9,15),.63,.88)
        h=.48+.18*salt-.21*pits-.11*erosion
        lum=.87+.11*salt-.14*pits-.08*erosion
        tint=np.stack([lum-.035*salt,lum+.015*salt,lum-.025*erosion],-1)
        rough=.79+.14*salt+.06*pits-.08*erosion;bump=6.0
    stats=[save(name+'_albedo.png',tint),save(name+'_normal.png',positive_y_normal(h,bump)),save(name+'_rough.png',rough)]
    # Height field periodic by construction; verify border neighbor jump is in
    # the same distribution as other pixel edges, not a separate seam.
    d=np.abs(h-np.roll(h,1,axis=1));e=np.abs(h-np.roll(h,1,axis=0))
    stats.append({'edge_neighbor_delta_x':float(d[:,0].mean()),'edge_neighbor_delta_y':float(e[0,:].mean()),'interior_dx_mean':float(d.mean()),'interior_dy_mean':float(e.mean()),'resolution':N,'seed':170181+index*1009})
    return stats

if __name__=='__main__':
    names=['iron_city','rust_desert','frost_garden','pressure_deep','edge_of_ship','echolight','folded_harbor']
    stats={name:generate(i,name) for i,name in enumerate(names)}
    (OUT/'material_manifest.json').write_text(json.dumps(stats,indent=2)+'\n')
    print(json.dumps({'materials':len(names),'maps':len(list(OUT.glob('*.png'))),'bytes':sum(p.stat().st_size for p in OUT.glob('*.png')),'seam_summary':{n:v[-1] for n,v in stats.items()}},indent=2))

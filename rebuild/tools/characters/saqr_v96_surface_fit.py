"""V96 isolated art candidate: ray-fit panels on actual previously built surfaces;: rebuild an original rescue/exploration chassis
with explicit beveled polygonal industrial shell design, not coaxial cylinders.
All actor transforms and original clip samplers remain byte-for-byte in JSON.
No real weapon components. Body study only; the source five-digit FPP studies
are untouched (TPP existing hands/feet retained deliberately)."""
import sys,copy,struct,json,hashlib,math
from pathlib import Path
import numpy as np
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:]);d,b=read_glb(src);old=copy.deepcopy(d);bb=bytearray(b)

def add(a,kind,component,target,ext=False):
    a=np.ascontiguousarray(a);bb.extend(b'\0'*((-len(bb))%4));i=len(d['bufferViews'])
    d['bufferViews'].append(dict(buffer=0,byteOffset=len(bb),byteLength=a.nbytes,target=target));bb.extend(a.tobytes());j=len(d['accessors'])
    v=dict(bufferView=i,componentType=component,type=kind,count=len(a))
    if ext:v.update(min=a.min(0).tolist(),max=a.max(0).tolist())
    d['accessors'].append(v);return j

def mat(name,c,m,r,em=None):
    q=dict(name=name,pbrMetallicRoughness=dict(baseColorFactor=[*c,1],metallicFactor=m,roughnessFactor=r))
    if em:q['emissiveFactor']=em
    d['materials'].append(q);return len(d['materials'])-1
# restrained fictional rescue worker palette; pure metal/non-metal split
CORE=mat('V96 carbon elastomer',(.018,.028,.034),0,.83)
METAL=mat('V96 burnished meteor steel',(.19,.25,.28),1,.38)
EDGE=mat('V96 worn bright bevel',(.48,.51,.48),1,.38)
TEAL=mat('V96 weatherproof deep petrol enamel',(.034,.105,.119),0,.39)
PALE=mat('V96 limestone ceramic shield',(.43,.40,.32),0,.49)
ORANGE=mat('V96 oxidized rescue orange',(.42,.091,.017),0,.43)
DARK=mat('V96 smoked optical ceramic',(.008,.012,.016),0,.2)
CYAN=mat('V96 signal telemetry',(.03,.16,.20),0,.25,[.025,.38,.46])
AMBER=mat('V96 warm indicator',(.20,.055,.008),0,.32,[.45,.095,.012])

def norm(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);v=np.zeros_like(V)
    for i in range(3):np.add.at(v,F[:,i],n)
    return v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-12)
class Geo:
    def __init__(self):self.v=[];self.f=[];self.m=[];self.pieces=[];self.fit=[]
    def append(self,V,F,M,name):
        V=np.asarray(V,float);F=np.asarray(F,int);M=np.asarray(M,int)
        # check each closed piece and ensure outward winding using signed volume
        if np.sum(np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])))<0:F=F[:,::-1]
        E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1)
        _,c=np.unique(E,axis=0,return_counts=True);assert np.all(c==2),(name,c.tolist())
        n=len(self.v);self.v.extend(V.tolist());self.f.extend((F+n).tolist());self.m.extend(M.tolist())
        self.pieces.append({'name':name,'verts':len(V),'tris':len(F),'closed_piece':True})
    def section(self,prof,shape,name,lightmat=CORE,side=CORE):
        # Exact non-circular asymmetric 8-corner polygon. Round corners only
        # 18% of adjacent edge; long flat faces deliberately retain silhouette.
        shape=np.asarray(shape,float);p=[]
        for i,a in enumerate(shape):
            b=shape[i-1];c=shape[(i+1)%len(shape)]
            p.extend([(.82*a+.18*b),(.82*a+.18*c)])
        p=np.asarray(p);V=[];F=[];M=[]
        for y,cx,cz,rx,rz in prof:V.extend([(cx+x*rx,y,cz+z*rz)for x,z in p])
        k=len(p)
        for i in range(len(prof)-1):
            for j in range(k):
                a=i*k+j;c=i*k+(j+1)%k
                F.extend([(a,c,c+k),(a,c+k,a+k)])
                M.extend([lightmat if j%2==0 else side]*2)
        for i in [0,len(prof)-1]:
            y,cx,cz,*_=prof[i];c=len(V);V.append((cx,y,cz))
            for j in range(k):
                a=i*k+j;b=i*k+(j+1)%k;F.append((a,b,c)if i==0 else(c,b,a));M.append(side)
        self.append(V,F,M,name)
    def plate(self,pts,n,depth,bevel,frontmat,edgemat,name):
        # A true closed shell: rear skirt, full silhouette ridge, chamfered
        # front ring and a broad crown. Points may be artist-authored warped
        # polygon; thickness is in explicit 3-D, not a texture-only sticker.
        p=np.array(pts,float);center=p.mean(0);n=np.asarray(n,float);n/=np.linalg.norm(n)
        rings=[(.985,-depth*.72),(1.,0),(.91,bevel),(.73,bevel*1.24)]
        V=np.concatenate([center+(p-center)*scale+n*o for scale,o in rings]).tolist();k=len(p);F=[];M=[]
        for i in range(3):
            for j in range(k):
                a=i*k+j;b=i*k+(j+1)%k;F.extend([(a,b,b+k),(a,b+k,a+k)])
                M.extend([CORE if i==0 else edgemat if i==1 else frontmat]*2)
        for row in [0,3]:
            c=len(V);V.append((center+n*rings[row][1]).tolist())
            for j in range(k):
                a=row*k+j;b=row*k+(j+1)%k;F.append((a,b,c)if row==0 else(c,b,a));M.append(frontmat if row==3 else CORE)
        # Actual surface support from all previously built triangles: fit each
        # ring to the support (including other mounted panels). Keep upper
        # face outside the underlying skin; preserve authored X/Y contour.
        prior=np.asarray(self.v,float);faces=np.asarray(self.f,int)
        A=prior[faces[:,0]];B=prior[faces[:,1]];C=prior[faces[:,2]]
        E1=B-A;E2=C-A;H=np.cross(np.broadcast_to(n,E2.shape),E2)
        det=np.einsum('ij,ij->i',E1,H);valid=np.abs(det)>1e-10
        inv=np.divide(1,det,out=np.zeros_like(det),where=valid)
        v=np.asarray(V,float);hits=0;shifts=[]
        # Keep the authored thickness (interior back ring can intersect
        # intentionally; top and bevel must be raised beyond support).
        # Use same offset on corresponding column across rings to avoid
        # destroying thickness between upper and lower shell surfaces.
        for j in range(k):
            origin=p[j]-n*.5;S=origin-A;u=inv*np.einsum('ij,ij->i',S,H)
            Q=np.cross(S,E1);w=inv*(Q@n);t=inv*np.einsum('ij,ij->i',E2,Q)
            good=valid&(u>=-1e-8)&(w>=-1e-8)&(u+w<=1+1e-8)&(t>=0)&(t<1)
            if good.any():hits+=1
            support=float(t[good].max()-.5) if good.any() else -1
            shift=max(0.,support+.005)
            shifts.append(shift)
        # Fit the exact triangles at each new vertex, not only outline
        # points. Each top ring must be at least 3.5mm outside its support.
        # Planar projection follows authored normals; inner ring is a local
        # smooth offset and doesn't expose mismatched low-poly intersections.
        for i in range(len(v)):
            row=i//k if i<4*k else 3 if i==4*k+1 else 0
            P0=v[i];origin=P0-n*.5;S=origin-A;u=inv*np.einsum('ij,ij->i',S,H)
            Q=np.cross(S,E1);w=inv*(Q@n);t=inv*np.einsum('ij,ij->i',E2,Q)
            good=valid&(u>=-1e-8)&(w>=-1e-8)&(u+w<=1+1e-8)&(t>=0)&(t<1)
            if good.any():
                target=(.0035 if row>=1 else -depth*.45)
                delta=max(0.,float(t[good].max()-.5)+target)
                v[i]+=n*delta
        self.fit.append({'piece':name,'outline_hits':hits,'outline_vertices':k,'outline_positive_shifts':sum(x>0 for x in shifts),'max_outline_shift_m':max(shifts)})
        self.append(v,F,M,name)
    def emit(self,owner):
        V=np.asarray(self.v,float);F=np.asarray(self.f,int);L=np.asarray(self.m,int);N=norm(V,F)
        at={'POSITION':add(V.astype('<f4'),'VEC3',5126,34962,True),'NORMAL':add(N.astype('<f4'),'VEC3',5126,34962)}
        q=next(n for n in d['nodes']if n['name']==owner+' · authored shell')
        d['meshes'][q['mesh']]['primitives']=[dict(attributes=at.copy(),indices=add(F[L==m].ravel().astype('<u2'),'SCALAR',5123,34963),material=int(m),mode=4)for m in np.unique(L)]
        metrics[owner]={'pieces':self.pieces,'surface_fit':self.fit,'vertices':len(V),'tris':len(F),'bounds':[V.min(0).tolist(),V.max(0).tolist()]}
# Broad front, clipped posterior corners. Individual shell pieces deliberate
# islands over flexible core, as an industrial suit can be serviced independently.
shape=[(-.66,-1),(.66,-1),(1,-.60),(1,.50),(.66,1),(-.66,1),(-1,.50),(-1,-.60)]
metrics={}
g=Geo()
g.section([(1.54,0,.006,.065,.061),(1.56,0,.008,.091,.092),(1.625,0,.01,.115,.118),(1.695,0,.006,.112,.116),(1.755,0,.02,.096,.094),(1.788,0,.03,.066,.064)],shape,'angular graphite cranial core',DARK,METAL)
# Single diagonal angular flight mask; sloped asymmetric seam on original
# fictional character, not based on existing comic/movie design.
g.plate([(-.103,1.688,-.104),(-.099,1.743,-.075),(-.064,1.78,-.044),(.055,1.78,-.044),(.102,1.742,-.081),(.103,1.688,-.108),(.043,1.678,-.141),(-.041,1.678,-.141)],(0,0,-1),.022,.012,TEAL,EDGE,'crown brow blade')
# left/right split optical "feather notches" above cheek blades
for s in [-1,1]:
    def pts(P):return [(s*x,y,z)for x,y,z in P]
    g.plate(pts([(.009,1.671,-.144),(.041,1.684,-.136),(.099,1.7,-.109),(.098,1.681,-.111),(.048,1.659,-.144),(.012,1.649,-.143)]),(0,0,-1),.004,.005,DARK,METAL,'slanted optical recess '+str(s))
    g.plate(pts([(.017,1.669,-.151),(.047,1.683,-.142),(.089,1.694,-.118),(.086,1.688,-.119),(.045,1.672,-.144),(.017,1.662,-.151)]),(0,0,-1),.002,.001,CYAN,CYAN,'recess signal '+str(s))
    g.plate(pts([(.014,1.642,-.127),(.049,1.655,-.126),(.104,1.675,-.095),(.113,1.641,-.067),(.091,1.594,-.083),(.052,1.575,-.104),(.018,1.59,-.13)]),(s*.12,.0,-.99),.021,.012,PALE,EDGE,'cut cheek plate '+str(s))
    g.plate(pts([(.107,1.705,-.074),(.117,1.68,-.04),(.121,1.619,.030),(.099,1.59,.06),(.112,1.658,.094),(.118,1.719,.052)]),(s,0,.10),.014,.006,TEAL,METAL,'swept temple body '+str(s))
g.plate([(-.028,1.649,-.15),(0,1.668,-.157),(.028,1.649,-.15),(.025,1.592,-.137),(0,1.568,-.127),(-.025,1.592,-.137)],(0,0,-1),.023,.009,METAL,EDGE,'structural divided chin keel')
g.emit('Head')
# Thorax V-shaped silhouette: long central fixed chest brace + raised panels with
# primary proportions locked to actual shoulders; abdomen dark robotic flex.
g=Geo();g.section([(.935,0,.018,.125,.090),(.968,0,.015,.139,.108),(1.09,0,.016,.147,.117),(1.19,0,.015,.18,.142),(1.3,0,.015,.202,.152),(1.38,0,.012,.211,.131),(1.43,0,.013,.150,.09),(1.468,0,.005,.073,.061),(1.53,0,.005,.052,.050)],shape,'recessed thorax frame',CORE,METAL)
for s in [-1,1]:
    def pts(P):return [(s*x,y,z)for x,y,z in P]
    g.plate(pts([(.024,1.43,-.08),(.117,1.435,-.061),(.198,1.373,-.066),(.198,1.295,-.100),(.143,1.223,-.127),(.045,1.251,-.142),(.019,1.316,-.141)]),(0,0,-1),.044,.015,PALE if s==-1 else TEAL,EDGE,'suspended ceramic thorax shield '+str(s))
    g.plate(pts([(.069,1.409,-.101),(.162,1.405,-.079),(.189,1.382,-.080),(.164,1.363,-.102),(.083,1.365,-.131)]),(0,0,-1),.004,.003,TEAL if s==-1 else ORANGE,METAL,'slim upper-chest service panel '+str(s))
    for i in range(3):
        y=1.067+i*.050;x=.132+i*.010
        g.plate(pts([(.036,y+.015,-.101),(x,y+.032,-.067),(x+.005,y+.003,-.073),(.045,y-.02,-.113)]),(0,0,-1),.016,.007,METAL,EDGE,'floating abdominal rib '+str(s)+'-'+str(i))
    g.plate(pts([(.036,1.44,.083),(.129,1.416,.101),(.175,1.365,.123),(.160,1.206,.151),(.064,1.13,.139),(.033,1.20,.209)]),(0,0,1),.030,.017,TEAL,METAL,'vertical rear shoulder spine shield '+str(s))
g.plate([(-.046,1.422,-.112),(.046,1.422,-.112),(.051,1.29,-.15),(0,1.223,-.158),(-.051,1.29,-.15)],(0,0,-1),.02,.011,METAL,EDGE,'axial chest brace')
g.plate([(-.014,1.348,-.169),(.014,1.348,-.169),(.010,1.307,-.174),(0,1.295,-.176),(-.010,1.307,-.174)],(0,0,-1),.003,.002,AMBER,AMBER,'vertical telemetry key')
g.plate([(-.038,1.43,.07),(.038,1.43,.07),(.061,1.31,.195),(.042,1.17,.214),(-.042,1.17,.214),(-.061,1.31,.195)],(0,0,1),.038,.011,METAL,EDGE,'rear sealed column')
g.emit('Torso')
# The hip plate is narrow, letting the lower body read more athletic; well
# defined diagonal skirt instead of broad circular pelvic shield.
g=Geo();g.section([(.786,0,.015,.135,.089),(.832,0,.012,.177,.112),(.89,0,.014,.179,.119),(.935,0,.006,.145,.090),(.975,0,.005,.123,.075)],shape,'pelvis carbon core',CORE,METAL)
for s in (-1,1):
    p=[(s*x,y,z)for x,y,z in [(.022,.942,-.106),(.117,.928,-.069),(.169,.873,-.060),(.137,.813,-.071),(.070,.848,-.114),(.03,.871,-.121)]]
    g.plate(p,(0,0,-1),.024,.010,TEAL,EDGE,'tapered lateral hip panel '+str(s))
g.plate([(-.040,.94,-.111),(.040,.94,-.111),(.047,.868,-.131),(0,.825,-.111),(-.047,.868,-.131)],(0,0,-1),.012,.008,METAL,EDGE,'central hip plate')
g.emit('heroRig')
# upper limbs follow measured joint coordinate paths; no changes to pivots.
for s,sd in [(-1,'L'),(1,'R')]:
    g=Geo();sg=s
    g.section([(1.144,s*.310,0,.054,.064),(1.177,s*.301,0,.071,.075),(1.28,s*.275,0,.085,.082),(1.367,s*.253,0,.078,.080),(1.424,s*.252,0,.058,.067)],shape,'upper arm support',CORE,METAL)
    # narrow tapered pauldron that gives added direction to the shoulders
    g.plate([(s*x,y,z)for x,y,z in [(.174,1.388,-.051),(.240,1.451,-.045),(.309,1.423,-.057),(.352,1.362,-.060),(.325,1.284,-.065),(.250,1.313,-.090),(.199,1.347,-.073)]],(0,0,-1),.038,.013,PALE if s==-1 else TEAL,EDGE,'articulated shoulder cap')
    g.plate([(s*x,y,z)for x,y,z in [(.231,1.29,-.054),(.303,1.292,-.074),(.346,1.218,-.059),(.325,1.176,-.064),(.275,1.203,-.074)]],(0,0,-1),.024,.008,TEAL,METAL,'upper-arm blade')
    g.emit('Arm.'+sd)
    g=Geo();g.section([(-.217,s*.012,-.006,.048,.045),(-.187,s*.01,-.006,.058,.062),(-.1,0,-.01,.068,.077),(-.04,0,-.007,.076,.076),(.025,-s*.005,-.005,.07,.067),(.057,0,0,.057,.057)],shape,'forearm graphite core',CORE,METAL)
    g.plate([(-.043,.029,-.069),(.042,.029,-.069),(.069,-.035,-.069),(.055,-.164,-.054),(s*.012,-.191,-.057),(-.048,-.144,-.060)],(0,0,-1),.019,.012,TEAL,EDGE,'forearm forward shield')
    g.plate([(-.042,-.044,-.086),(.04,-.044,-.086),(.032,-.067,-.091),(-.029,-.075,-.089)],(0,0,-1),.004,.002,CYAN if s<0 else AMBER,METAL,'small service strip')
    g.emit('Forearm.'+sd)
    g=Geo();g.section([(.494,s*.125,.006,.060,.070),(.539,s*.125,.005,.072,.073),(.661,s*.117,.011,.088,.093),(.775,s*.109,.009,.097,.103),(.838,s*.108,.008,.072,.081)],shape,'femur graphite housing',CORE,METAL)
    g.plate([(s*x,y,z)for x,y,z in [(.054,.790,-.073),(.14,.804,-.068),(.187,.729,-.062),(.177,.605,-.071),(.138,.55,-.082),(.070,.59,-.071),(.051,.697,-.082)]],(0,0,-1),.028,.012,TEAL,EDGE,'long tapered thigh blade')
    g.plate([(s*x,y,z)for x,y,z in [(.08,.767,-.096),(.129,.778,-.100),(.151,.747,-.098),(.114,.729,-.105)]],(0,0,-1),.006,.002,PALE,METAL,'upper thigh inset')
    g.emit('Leg.'+sd)
    g=Geo();g.section([(-.373,0,.009,.051,.056),(-.32,0,.012,.065,.063),(-.24,0,.013,.065,.074),(-.14,0,.014,.074,.08),(-.06,0,.010,.070,.076),(.021,0,.009,.080,.078),(.072,0,.004,.048,.048)],shape,'shin graphite housing',CORE,METAL)
    g.plate([(-.035,-.333,-.059),(.035,-.333,-.059),(.066,-.226,-.059),(.062,-.069,-.066),(.034,-.031,-.078),(-.035,-.031,-.078),(-.068,-.069,-.066),(-.059,-.226,-.059)],(0,0,-1),.028,.010,PALE,EDGE,'shaped greave guard')
    g.plate([(-.052,.011,-.068),(-.026,.052,-.06),(.026,.052,-.06),(.052,.011,-.068),(.039,-.046,-.084),(0,-.069,-.089),(-.039,-.046,-.084)],(0,0,-1),.015,.010,TEAL,EDGE,'separate patella cap')
    g.plate([(-.01,-.096,-.088),(.01,-.096,-.088),(.009,-.207,-.084),(-.009,-.217,-.084)],(0,0,-1),.003,.002,CYAN if s<0 else AMBER,METAL,'thin shin indicator')
    g.emit('Shin.'+sd)
# Export duplicated static source body content untouched for hands/feet.
assert d['nodes']==old['nodes'] and d['animations']==old['animations']
for n in old['nodes']:
    if n.get('name','').startswith(('Hand.','Foot.')) and 'mesh'in n:assert d['meshes'][n['mesh']]==old['meshes'][n['mesh']]
bb.extend(b'\0'*((-len(bb))%4));d['buffers'][0]['byteLength']=len(bb)
j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bb))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bb),b'BIN\0')+bb)
r=dict(source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),output_sha256=hashlib.sha256(out.read_bytes()).hexdigest(),rebuilt=metrics,closed_pieces=sum(len(x['pieces'])for x in metrics.values()),triangles=sum(x['tris']for x in metrics.values()),original_nodes_exact=True,original_animation_channels_exact=sum(len(a['channels'])for a in d['animations']),existing_hand_foot_meshes_unchanged=True,scope='isolated whole-body hard surface art, existing hands/feet intentionally unchanged; not a gameplay merge')
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print({k:v for k,v in r.items()if k!='rebuilt'})

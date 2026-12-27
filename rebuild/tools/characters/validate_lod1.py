"""Check actual near/LOD1 glTF binaries, layout and clip parity (not merely filenames)."""
import os,json,struct,hashlib, numpy as np
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
NEAR=ROOT/'game/assets/characters'
LOD=Path(os.environ.get('SCRAP_LOD_OUT',NEAR/'lod1'))
OUTPUT=Path(os.environ.get('SCRAP_LOD_METRICS',ROOT/'docs/character-lod1-metrics.json'))
NAMES='patrol erased beast rust silence zero captain'.split()

def rot(q):
    x,y,z,w=q
    return np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])

class Asset:
    def __init__(self,path):
        b=path.read_bytes();h=hashlib.sha256(b).hexdigest()
        magic,version,size=struct.unpack_from('<4sII',b)
        jl,jt=struct.unpack_from('<I4s',b,12)
        assert magic==b'glTF' and version==2 and size==len(b) and jt==b'JSON'
        j=self.doc=json.loads(b[20:20+jl]);bl,bt=struct.unpack_from('<I4s',b,20+jl)
        self.raw=b[28+jl:28+jl+bl];assert bt==b'BIN\0'
        assert len(self.raw)==bl and bl>=j['buffers'][0]['byteLength']
        vertices=[];tris=surfaces=0; uv_tiles=set()
        self.joints={};self.clips={};zero_uv=total_uv=0
        def walk(i,parent):
            nonlocal tris,surfaces,zero_uv,total_uv
            n=j['nodes'][i]
            q=n.get('rotation',[0,0,0,1]);t=n.get('translation',[0,0,0]);s=n.get('scale',[1,1,1])
            m=np.eye(4);m[:3,:3]=rot(q)@np.diag(s);m[:3,3]=t
            if 'matrix' in n:m=np.array(n['matrix']).reshape(4,4).T
            w=parent@m
            if 'mesh' not in n:self.joints[n['name']]=w
            else:
                for p in j['meshes'][n['mesh']]['primitives']:
                    assert p.get('mode',4)==4 and {'POSITION','NORMAL','TEXCOORD_0','COLOR_0'}<=set(p['attributes']), path
                    P=self.acc(p['attributes']['POSITION']);N=self.acc(p['attributes']['NORMAL']);U=self.acc(p['attributes']['TEXCOORD_0']);C=self.acc(p['attributes']['COLOR_0'])
                    I=self.acc(p['indices']).reshape(-1)
                    assert len(P)==len(N)==len(U)==len(C) and len(I)%3==0 and I.min()>=0 and I.max()<len(P)
                    assert all(np.isfinite(x).all() for x in (P,N,U,C))
                    assert np.max(np.abs(np.linalg.norm(N,axis=1)-1))<.02
                    # Degenerate UVs are measured transparently; normal geometry must still pass.
                    Utri=U[I].reshape(-1,3,2)
                    area=np.abs((Utri[:,1,0]-Utri[:,0,0])*(Utri[:,2,1]-Utri[:,0,1])-(Utri[:,1,1]-Utri[:,0,1])*(Utri[:,2,0]-Utri[:,0,0]))
                    zero_uv+=int((area<1e-12).sum());total_uv+=len(area)
                    if '/lod' in str(path).lower() or path.parent==LOD:
                        # Six palette tiles; UV islands stay strictly inside each tile.
                        assert (U>=0).all() and (U<=1).all()
                        tiles=np.floor(U[:,0]*6).astype(int)
                        assert (tiles>=0).all() and (tiles<6).all()
                        uv_tiles.update(map(int,np.unique(tiles)))
                        assert (tiles[I].reshape(-1,3)==tiles[I].reshape(-1,3)[:,:1]).all()
                    vertices.append((w@np.c_[P,np.ones(len(P))].T).T[:,:3]);tris+=len(I)//3;surfaces+=1
            for child in n.get('children',[]):walk(child,w)
        for i in j['scenes'][j.get('scene',0)]['nodes']:walk(i,np.eye(4))
        for a in j.get('animations',[]):
            ch={}
            for c in a['channels']:
                sam=a['samplers'][c['sampler']];tgt=c['target'];name=j['nodes'][tgt['node']]['name'];t=self.acc(sam['input']);v=self.acc(sam['output'])
                ch[(name,tgt['path'])]=(t.copy(),v.copy())
            self.clips[a['name']]=ch
        v=np.concatenate(vertices);lo=v.min(axis=0);hi=v.max(axis=0)
        self.bounds=(lo,hi)
        self.report=dict(bytes=len(b),sha256=h,triangles=tris,mesh_nodes=sum('mesh' in n for n in j['nodes']),surfaces=surfaces,materials=len(j.get('materials',[])),images=len(j.get('images',[])),min_xyz_m=[round(float(x),4) for x in lo],max_xyz_m=[round(float(x),4) for x in hi],uv_degenerate_triangles=zero_uv,uv_triangles=total_uv,emissive_palette_tiles=sorted(uv_tiles),joint_count=len(self.joints),clip_channels={k:len(v) for k,v in self.clips.items()})
    def acc(self,i):
        a=self.doc['accessors'][i];v=self.doc['bufferViews'][a['bufferView']]
        dt=np.dtype({5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        stride=v.get('byteStride',dt.itemsize*n);off=v.get('byteOffset',0)+a.get('byteOffset',0)
        return np.ndarray((a['count'],n),dtype=dt,buffer=self.raw,offset=off,strides=(stride,dt.itemsize))

records=[]
for name in NAMES:
    high=Asset(NEAR/(name+'.glb'));low=Asset(LOD/(name+'.glb'))
    assert set(high.joints)==set(low.joints),(name,high.joints.keys(),low.joints.keys())
    joint_error=max(float(np.max(np.abs(high.joints[j]-low.joints[j]))) for j in high.joints)
    assert joint_error<2e-5,(name,joint_error)
    assert set(high.clips)==set(low.clips)=={'Idle','Walk','Attack','Stagger','Death'}
    max_clip_error=0.;nchannels=0
    for k in high.clips:
        chH,chL=high.clips[k],low.clips[k];assert set(chH)==set(chL),(name,k,chH.keys(),chL.keys())
        for ch,(t,v) in chH.items():
            tl,vl=chL[ch];assert t.shape==tl.shape and v.shape==vl.shape,(name,k,ch)
            # Quaternion orientation q and -q equivalent; use sign-invariant comparison.
            if ch[1]=='rotation':vl=np.where((v*vl).sum(axis=-1,keepdims=True)<0,-vl,vl)
            e=float(np.max(np.abs(v-vl)));et=float(np.max(np.abs(t-tl)));max_clip_error=max(max_clip_error,et,e);nchannels+=1
    assert max_clip_error<2e-5,(name,max_clip_error)
    loH,hiH=high.bounds;loL,hiL=low.bounds
    bound_error=float(max(np.max(np.abs(loH-loL)),np.max(np.abs(hiH-hiL))))
    height_diff=float(abs((hiH-loH)[1]-(hiL-loL)[1]))
    # Bounding edge tolerance scales by intended actor height (not by an arbitrary normalized scene).
    max_bound_tolerance=max(.026,.035*float(hiH[1]-loH[1]))
    assert bound_error<=max_bound_tolerance,(name,bound_error,max_bound_tolerance)
    high_tri=high.report['triangles'];low_tri=low.report['triangles'];high_surface=high.report['surfaces'];low_surface=low.report['surfaces']
    assert low_tri/high_tri<.45,(name,low_tri,high_tri)
    assert low_surface<high_surface and low_surface<=low.report['mesh_nodes'],(name,low_surface,high_surface)
    assert low.report['materials']==1 and low.report['images']==1
    tiles=low.report['emissive_palette_tiles'];assert 0 in tiles and len(tiles)>=2,(name,tiles)
    lm=low.doc['materials'][0]
    assert lm['emissiveTexture']['index']==0 and lm['extensions']['KHR_materials_emissive_strength']['emissiveStrength']>=1.
    records.append(dict(name=name,near=high.report,lod1=low.report,triangle_reduction_percent=round(100*(1-low_tri/high_tri),2),surface_reduction_percent=round(100*(1-low_surface/high_surface),2),max_joint_error=joint_error,max_clip_value_error=max_clip_error,identical_clip_channels=nchannels,max_bound_edge_error_m=round(bound_error,5),height_difference_m=round(height_diff,5),bound_tolerance_m=round(max_bound_tolerance,5)))
    print(f"{name}: triangles {high_tri} -> {low_tri}; surfaces {high_surface} -> {low_surface}; max bound delta {bound_error*1000:.1f} mm; {nchannels} clip channels checked / max error {max_clip_error}")
OUTPUT.write_text(json.dumps({"scope":"actual glTF binary geometry, rest pivot/clip and material parity. No actual mobile FPS claimed.","actors":records},indent=2)+"\n")

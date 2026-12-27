"""Original actor mobile profile: exact indexed topology and rigid-joint
animation, baked source albedo at each vertex, opaque surfaces grouped per
moving mesh. Source texture micro-grain is approximated only in Performance.
All emissive/non-opaque materials stay exact. Balanced/Quality original files
and the independent LOD1 assets are never edited.
"""
from pathlib import Path
from collections import defaultdict
import numpy as np
import copy,hashlib,io,json,struct
from PIL import Image
from pack_gauntlet_mobile import read_glb,accessor,DT

def srgb_linear(v):
    v=np.asarray(v,dtype=np.float64)/255
    return np.where(v<=.04045,v/12.92,((v+.055)/1.055)**2.4)

def bilinear_repeat(img,uv):
    # glTF UV origin is top-left; per-texel center convention, wrap both axes.
    h,w=img.shape[:2]
    x=uv[:,0]*w-.5;y=uv[:,1]*h-.5
    ix=np.floor(x).astype(int);iy=np.floor(y).astype(int)
    fx=x-ix;fy=y-iy
    a=img[iy%h,ix%w];b=img[iy%h,(ix+1)%w]
    c=img[(iy+1)%h,ix%w];d=img[(iy+1)%h,(ix+1)%w]
    return (a*(1-fx[:,None])+b*fx[:,None])*(1-fy[:,None])+(c*(1-fx[:,None])+d*fx[:,None])*fy[:,None]

def source_image(doc,bin_,texture):
    im=doc['images'][doc['textures'][texture]['source']]
    v=doc['bufferViews'][im['bufferView']];p=v.get('byteOffset',0)
    return srgb_linear(np.array(Image.open(io.BytesIO(bin_[p:p+v['byteLength']])).convert('RGB')))

def preserved(m):
    return bool(m.get('emissiveFactor') or m.get('alphaMode','OPAQUE')!='OPAQUE' or m.get('name')=='Dark glass')

def transformed_colors(doc,binary,prim,imagecache):
    a=prim['attributes'];c=accessor(doc,binary,a['COLOR_0'])
    assert c.dtype==np.uint16 and doc['accessors'][a['COLOR_0']]['normalized']
    if preserved(doc['materials'][prim['material']]):return c
    m=doc['materials'][prim['material']]['pbrMetallicRoughness']
    factor=np.array(m.get('baseColorFactor',[1,1,1,1]))
    col=c.astype(np.float64)/65535*factor
    if 'baseColorTexture' in m:
        idx=m['baseColorTexture']['index']
        if idx not in imagecache:imagecache[idx]=source_image(doc,binary,idx)
        uv=accessor(doc,binary,a['TEXCOORD_0'])
        col[:,:3]*=bilinear_repeat(imagecache[idx],uv)
    return np.rint(np.clip(col,0,1)*65535).astype('<u2')

def pack(src_path,dest_path):
    src,original=read_glb(src_path);doc=copy.deepcopy(src);out=bytearray(original)
    oldhash=hashlib.sha256(src_path.read_bytes()).hexdigest()
    assert not doc.get('skins')
    def add(data,target=None):
        out.extend(b'\0'*((-len(out))%4))
        idx=len(doc['bufferViews']);v={'buffer':0,'byteOffset':len(out),'byteLength':len(data)}
        if target:v['target']=target
        doc['bufferViews'].append(v);out.extend(data);return idx
    def acc(data,component,kind,normalized=False,index=False):
        d=np.ascontiguousarray(data,dtype=DT[component]);idx=len(doc['accessors'])
        row={'bufferView':add(d.tobytes(),34963 if index else 34962),'componentType':component,'count':len(d),'type':kind}
        if normalized:row['normalized']=True
        if kind=='VEC3' and not normalized:row['min']=d.min(0).tolist();row['max']=d.max(0).tolist()
        doc['accessors'].append(row);return idx
    materials=[{'name':'Mobile baked base palette','doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[1,1,1,1],'roughnessFactor':.75,'metallicFactor':0}}]
    keep={}
    for i,m in enumerate(src['materials']):
        if preserved(m):
            assert 'baseColorTexture' not in m.get('pbrMetallicRoughness',{}),m['name']
            keep[i]=len(materials);materials.append(copy.deepcopy(m))
    images={};mapping=[];tri=vertices=0
    for mesh in doc['meshes']:
        groups=defaultdict(list)
        for prim in mesh['primitives']:groups[keep.get(prim['material'],0)].append(prim)
        result=[]
        for mat,group in sorted(groups.items()):
            attrs=defaultdict(list);indices=[];offset=0
            for prim in group:
                assert prim.get('mode',4)==4
                a=prim['attributes'];assert set(a)=={'POSITION','NORMAL','TEXCOORD_0','COLOR_0'}
                pos=accessor(src,original,a['POSITION']);n=len(pos)
                attrs['POSITION'].append(pos);attrs['NORMAL'].append(accessor(src,original,a['NORMAL']))
                attrs['TEXCOORD_0'].append(accessor(src,original,a['TEXCOORD_0']))
                attrs['COLOR_0'].append(transformed_colors(src,original,prim,images))
                idx=accessor(src,original,prim['indices']).reshape(-1).astype(np.uint32)
                indices.append(idx+offset);offset+=n;tri+=len(idx)//3;vertices+=n
            map_={}
            for attr,arrays in attrs.items():
                map_[attr]=acc(np.concatenate(arrays),5123 if attr=='COLOR_0' else 5126,'VEC4' if attr=='COLOR_0' else ('VEC2' if attr=='TEXCOORD_0' else 'VEC3'),attr=='COLOR_0')
            result.append({'attributes':map_,'indices':acc(np.concatenate(indices),5123 if offset<65536 else 5125,'SCALAR',index=True),'material':mat,'mode':4})
        mesh['primitives']=result
    doc['materials']=materials
    for key in ['textures','images','samplers']:doc.pop(key,None)
    used=set()
    for mesh in doc['meshes']:
        for prim in mesh['primitives']:used.update(prim['attributes'].values());used.add(prim['indices'])
    for a in doc['animations']:
        for sm in a['samplers']:used.update((sm['input'],sm['output']))
    amap={i:k for k,i in enumerate(sorted(used))};newacc=[copy.deepcopy(doc['accessors'][i]) for i in sorted(used)]
    vused={a['bufferView'] for a in newacc};vmap={i:k for k,i in enumerate(sorted(vused))}
    views=[];binary=bytearray()
    for i in sorted(vused):
        v=copy.deepcopy(doc['bufferViews'][i]);start=v.get('byteOffset',0)
        binary.extend(b'\0'*((-len(binary))%4));v['byteOffset']=len(binary)
        binary.extend(out[start:start+v['byteLength']]);views.append(v)
    for a in newacc:a['bufferView']=vmap[a['bufferView']]
    for m in doc['meshes']:
        for prim in m['primitives']:prim['attributes']={k:amap[v] for k,v in prim['attributes'].items()};prim['indices']=amap[prim['indices']]
    for a in doc['animations']:
        for sm in a['samplers']:sm['input']=amap[sm['input']];sm['output']=amap[sm['output']]
    doc['accessors']=newacc;doc['bufferViews']=views
    binary.extend(b'\0'*((-len(binary))%4));doc['buffers']=[{'byteLength':len(binary)}]
    j=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
    raw=struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary
    assert hashlib.sha256(src_path.read_bytes()).hexdigest()==oldhash
    dest_path.parent.mkdir(parents=True,exist_ok=True);dest_path.write_bytes(raw)
    return {'source_sha256':oldhash,'mobile_sha256':hashlib.sha256(raw).hexdigest(),'source_bytes':src_path.stat().st_size,'mobile_bytes':len(raw),
            'triangles':tri,'vertices':vertices,'source_surfaces':sum(len(m['primitives']) for m in src['meshes']),'mobile_surfaces':sum(len(m['primitives']) for m in doc['meshes']),'animation_channels':sum(len(a['channels']) for a in src['animations'])}

def validate(src_path,dest_path):
    src,a=read_glb(src_path);dst,b=read_glb(dest_path);checks=0;fails=[];actual_tri=0;cache={}
    def check(ok,label):
        nonlocal checks
        checks+=1
        if not ok:fails.append(label)
    check(src['nodes']==dst['nodes'] and src['scenes']==dst['scenes'],'exact scene graph and joint pivots')
    keep={i:k+1 for k,(i,m) in enumerate((i,m) for i,m in enumerate(src['materials']) if preserved(m))}
    check(all(src['materials'][i]==dst['materials'][j] for i,j in keep.items()),'exact emissive and special materials')
    for om,nm in zip(src['meshes'],dst['meshes']):
        for new in nm['primitives']:
            old=[p for p in om['primitives'] if keep.get(p['material'],0)==new['material']]
            offset=0;idx=[]
            for prim in old:
                a0=prim['attributes'];a1=new['attributes'];n=len(accessor(src,a,a0['POSITION']))
                for key in ['POSITION','NORMAL','TEXCOORD_0']:
                    check(np.array_equal(accessor(src,a,a0[key]),accessor(dst,b,a1[key])[offset:offset+n]),om['name']+' '+key)
                check(np.array_equal(transformed_colors(src,a,prim,cache),accessor(dst,b,a1['COLOR_0'])[offset:offset+n]),om['name']+' source-sampled palette')
                ids=accessor(src,a,prim['indices']).flatten().astype(np.uint32);idx.append(ids+offset);offset+=n;actual_tri+=len(ids)//3
            check(np.array_equal(np.concatenate(idx),accessor(dst,b,new['indices']).flatten()),om['name']+' exact indices')
    for old,new in zip(src['animations'],dst['animations']):
        check(old['channels']==new['channels'] and old.get('name')==new.get('name'),'exact animation channels')
        for s0,s1 in zip(old['samplers'],new['samplers']):
            for key in ['input','output']:check(np.array_equal(accessor(src,a,s0[key]),accessor(dst,b,s1[key])),'exact animation sampler')
    return {'checks':checks,'passed':checks-len(fails),'failed':fails,'triangles':actual_tri}

if __name__=='__main__':
    base=Path(__file__).resolve().parents[2]/'game/assets/characters'
    result={}
    for kind in ['hero','nora','zez','erased','beast','rust','silence','zero','captain','witness','tidewarden']:
        src=base/(kind+'.glb');dst=base/'mobile'/(kind+'.glb')
        info=pack(src,dst);info['validation']=validate(src,dst);result[kind]=info
        print(kind,info['source_surfaces'],'->',info['mobile_surfaces'],info['validation']['passed'],'/',info['validation']['checks'])
    (base/'mobile'/'manifest.json').write_text(json.dumps(result,indent=2)+'\n')
    assert not any(v['validation']['failed'] for v in result.values())

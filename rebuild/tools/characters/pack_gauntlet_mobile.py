"""Pack the original Saqr gauntlet into one material per articulated rigid mesh.

V30 packs only the non-emissive materials. The original amber emissive
surface is kept separate so other fragments do not sample emission/ORM maps.
No geometry decimation, no baked animation or modified rest pose. Original UVs
are affine mapped into periodic padded tiles so UVs outside [0,1] continue to
sample the same repeated grain. Original colors and all animation channels
are preserved. The Quality/Balance GLB is never written.
Requires numpy and Pillow.
"""
from pathlib import Path
import argparse, copy, hashlib, io, json, struct
import numpy as np
from PIL import Image

def read_glb(path):
    raw=path.read_bytes()
    magic,version,total=struct.unpack_from('<4sII',raw)
    assert magic==b'glTF' and version==2 and total==len(raw)
    n,typ=struct.unpack_from('<I4s',raw,12)
    assert typ==b'JSON'
    doc=json.loads(raw[20:20+n])
    size,typ=struct.unpack_from('<I4s',raw,20+n)
    assert typ==b'BIN\0'
    return doc,raw[28+n:28+n+size]

DT={5121:np.dtype('u1'),5123:np.dtype('<u2'),5125:np.dtype('<u4'),5126:np.dtype('<f4')}
SIZES={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def accessor(doc,binary,i):
    a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
    dt=DT[a['componentType']];count=SIZES[a['type']]
    return np.ndarray((a['count'],count),dt,binary,v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*count),dt.itemsize)).copy()

def png(arr):
    buf=io.BytesIO();Image.fromarray(arr).save(buf,format='PNG',optimize=True)
    return buf.getvalue()

def linear_to_srgb(values):
    v=np.array(values,dtype=float)
    return np.clip(np.rint(255*np.where(v<=.0031308,12.92*v,1.055*v**(1/2.4)-.055)),0,255).astype(np.uint8)

def pack(source,dest):
    doc,bin0=read_glb(source)
    src=copy.deepcopy(doc);source_hash=hashlib.sha256(source.read_bytes()).hexdigest()
    names=[m['name'] for m in src['materials']]
    assert names in (['Factory metal','Factory textile','Factory paint','Amber spark'],['Factory textile','Factory metal','Factory paint','Cyan beacon'])
    assert [m['pbrMetallicRoughness']['baseColorTexture']['index'] for m in src['materials'][:3]]==[0,1,2]
    assert len(src['images'])==3 and len(src['animations'])==5
    out=bytearray(bin0)
    def append_view(data,target=None):
        out.extend(b'\0'*((-len(out))%4))
        ix=len(doc['bufferViews']);row={'buffer':0,'byteOffset':len(out),'byteLength':len(data)}
        if target is not None:row['target']=target
        doc['bufferViews'].append(row);out.extend(data);return ix
    def append_acc(data,component,kind,normalized=False,target=34962,extents=False):
        data=np.ascontiguousarray(data,dtype=DT[component])
        row={'bufferView':append_view(data.tobytes(),target),'componentType':component,'count':data.shape[0],'type':kind}
        if normalized:row['normalized']=True
        if extents:row['min']=data.min(0).tolist();row['max']=data.max(0).tolist()
        ix=len(doc['accessors']);doc['accessors'].append(row);return ix
    cells=[]
    for image in src['images']:
        view=src['bufferViews'][image['bufferView']]
        start=view.get('byteOffset',0);cells.append(np.array(Image.open(io.BytesIO(bin0[start:start+view['byteLength']])).convert('RGB')))
    assert all(x.shape==(128,128,3) for x in cells)
    amber=src['materials'][3]['pbrMetallicRoughness']['baseColorFactor'][:3]
    cells.append(np.broadcast_to(linear_to_srgb(amber),(128,128,3)).copy())
    # 32 texels of periodic padding is wider than the maximum observed UV overflow.
    # Four 192x192 slots. GPU still samples original 128x128 texel density.
    w=128;pad=64 if names[-1]=='Cyan beacon' else 32;slot=w+2*pad;atlas_size=2*slot
    atlas=np.zeros((atlas_size,atlas_size,3),dtype=np.uint8)
    for i,cell in enumerate(cells):
        x=(i%2)*slot;y=(i//2)*slot
        atlas[y:y+slot,x:x+slot]=np.pad(cell,((pad,pad),(pad,pad),(0,0)),mode='wrap')
    triangles=vertices=0;max_uv_overflow=0.0
    for mesh in doc['meshes']:
        packed=[]
        # A single atlas material on each rigid node. Only the root's original
        # amber lens retains a second, emissive, material surface.
        for emissive in (False,True):
            group=[prim for prim in mesh['primitives'] if (prim['material']==3)==emissive]
            if not group:continue
            all_pos=[];all_norm=[];all_uv=[];all_col=[];all_idx=[];base=0
            for prim in group:
                assert prim.get('mode',4)==4
                i=prim['material'];a=prim['attributes']
                assert set(a)=={'POSITION','NORMAL','TEXCOORD_0','COLOR_0'}
                pos=accessor(src,bin0,a['POSITION']);norm=accessor(src,bin0,a['NORMAL'])
                uv=accessor(src,bin0,a['TEXCOORD_0']);color=accessor(src,bin0,a['COLOR_0'])
                ix=accessor(src,bin0,prim['indices']).reshape(-1).astype(np.uint32)
                assert color.dtype==np.uint16 and src['accessors'][a['COLOR_0']]['normalized']
                overflow=max(0.,-float(uv.min()),float(uv.max())-1.)
                max_uv_overflow=max(max_uv_overflow,overflow)
                assert overflow*w<pad-2,(mesh['name'],overflow)
                if not emissive:uv=(uv*w+np.array([(i%2)*slot+pad,(i//2)*slot+pad],dtype=np.float32))/atlas_size
                all_pos.append(pos);all_norm.append(norm);all_uv.append(uv);all_col.append(color)
                all_idx.append(ix+base);base+=len(pos);triangles+=len(ix)//3;vertices+=len(pos)
            attrs={'POSITION':append_acc(np.concatenate(all_pos),5126,'VEC3',extents=True),
                   'NORMAL':append_acc(np.concatenate(all_norm),5126,'VEC3'),
                   'TEXCOORD_0':append_acc(np.concatenate(all_uv),5126,'VEC2'),
                   'COLOR_0':append_acc(np.concatenate(all_col),5123,'VEC4',normalized=True)}
            indices=np.concatenate(all_idx)
            ix=append_acc(indices,5123 if base<65536 else 5125,'SCALAR',target=34963)
            packed.append({'attributes':attrs,'indices':ix,'material':1 if emissive else 0,'mode':4})
        mesh['primitives']=packed
    doc['images']=[{'name':'Saqr periodic base atlas','bufferView':append_view(png(atlas)),'mimeType':'image/png'}]
    doc['samplers']=[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}]
    doc['textures']=[{'sampler':0,'source':0}]
    # The Performance profile disables specular and uses vertex shading;
    # preserve the exact base texels and original lens. No extra texture
    # read for roughness or emission on the diffuse parts.
    doc['materials']=[{'name':'Saqr mobile diffuse atlas','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'roughnessFactor':0.5,'metallicFactor':0.0}},
                      copy.deepcopy(src['materials'][3])]
    # Compact unused geometry/texture data; preserve animation bytes by remapping
    # accessor identifiers only, never resampling or changing actual tracks.
    used=set()
    for m in doc['meshes']:
        for p in m['primitives']:used.update(p['attributes'].values());used.add(p['indices'])
    for a in doc['animations']:
        for s in a['samplers']:used.update((s['input'],s['output']))
    assert not doc.get('skins')
    amap={i:k for k,i in enumerate(sorted(used))}
    newacc=[copy.deepcopy(doc['accessors'][i]) for i in sorted(used)]
    vused={a['bufferView'] for a in newacc}|{i['bufferView'] for i in doc['images']}
    vmap={i:k for k,i in enumerate(sorted(vused))}
    newviews=[];buffer=bytearray()
    for i in sorted(vused):
        v=copy.deepcopy(doc['bufferViews'][i]);start=v.get('byteOffset',0)
        buffer.extend(b'\0'*((-len(buffer))%4));v['byteOffset']=len(buffer)
        buffer.extend(out[start:start+v['byteLength']]);newviews.append(v)
    for a in newacc:a['bufferView']=vmap[a['bufferView']]
    for im in doc['images']:im['bufferView']=vmap[im['bufferView']]
    for m in doc['meshes']:
        for p in m['primitives']:
            p['attributes']={k:amap[v] for k,v in p['attributes'].items()};p['indices']=amap[p['indices']]
    for a in doc['animations']:
        for s in a['samplers']:s['input']=amap[s['input']];s['output']=amap[s['output']]
    doc['accessors']=newacc;doc['bufferViews']=newviews
    buffer.extend(b'\0'*((-len(buffer))%4));doc['buffers']=[{'byteLength':len(buffer)}]
    j=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode('utf-8');j+=b' '*((-len(j))%4)
    raw=struct.pack('<4sII',b'glTF',2,28+len(j)+len(buffer))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(buffer),b'BIN\0')+buffer
    dest.parent.mkdir(exist_ok=True,parents=True);dest.write_bytes(raw)
    assert hashlib.sha256(source.read_bytes()).hexdigest()==source_hash
    return {'source_sha256':source_hash,'mobile_sha256':hashlib.sha256(raw).hexdigest(),'source_bytes':source.stat().st_size,'mobile_bytes':len(raw),
            'vertex_count':vertices,'triangles':triangles,'source_surfaces':sum(len(m['primitives']) for m in src['meshes']),'mobile_surfaces':sum(len(m['primitives']) for m in doc['meshes']),'mobile_texture_count':len(doc['textures']),
            'animation_channels':sum(len(a['channels']) for a in src['animations']),'max_uv_overflow':max_uv_overflow,'atlas_px':[atlas_size,atlas_size],'periodic_padding_px':pad}

if __name__=='__main__':
    p=argparse.ArgumentParser();base=Path(__file__).resolve().parents[2]/'game/assets/characters'
    p.add_argument('--source',type=Path,default=base/'hero_gauntlet.glb')
    p.add_argument('--output',type=Path,default=base/'hero_gauntlet_mobile.glb')
    p.add_argument('--metrics',type=Path)
    a=p.parse_args();assert a.source.resolve()!=a.output.resolve()
    result=pack(a.source,a.output);print(json.dumps(result,indent=2))
    if a.metrics:a.metrics.write_text(json.dumps(result,indent=2)+'\n')

"""Transfer authored vertex palette into the existing viewmodel binary.
Preserve every existing triangle order, normal, UV, joint, and animation.
Input authored candidate must have same per-primitive vertex arrays.
"""
import json,struct,sys
from pathlib import Path
import numpy as np
from pack_gauntlet_mobile import read_glb,accessor,DT,SIZES
def apply(source,author,dest):
    old,ob=read_glb(source);new,nb=read_glb(author)
    assert old['nodes']==new['nodes']
    assert [m['name'] for m in old['materials']]==[m['name'] for m in new['materials']]
    out=bytearray(ob);seen=set();vertex_count=0;changed=0
    for a,b in zip(old['meshes'],new['meshes']):
        assert a['name']==b['name'] and len(a['primitives'])==len(b['primitives'])
        for p,q in zip(a['primitives'],b['primitives']):
            assert p['material']==q['material']
            for attr in ('POSITION','NORMAL','TEXCOORD_0'):
                assert np.array_equal(accessor(old,ob,p['attributes'][attr]),accessor(new,nb,q['attributes'][attr])),(a['name'],attr)
            ci=p['attributes']['COLOR_0'];target=accessor(new,nb,q['attributes']['COLOR_0'])
            acc=old['accessors'][ci];v=old['bufferViews'][acc['bufferView']];dt=DT[acc['componentType']];count=SIZES[acc['type']]
            view=np.ndarray((acc['count'],count),dt,out,v.get('byteOffset',0)+acc.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*count),dt.itemsize))
            assert view.shape==target.shape
            if ci not in seen:
                vertex_count+=len(view);changed+=np.count_nonzero(np.any(view!=target,axis=1));view[:]=target;seen.add(ci)
            else:assert np.array_equal(view,target)
    j=json.dumps(old,ensure_ascii=False,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
    dest.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(out))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(out),b'BIN\0')+out)
    final,fb=read_glb(dest)
    assert final==old
    for m in old['meshes']:
        for p in m['primitives']:
            for ix in [p['indices']]+[p['attributes'][x] for x in ('POSITION','NORMAL','TEXCOORD_0')]:
                assert np.array_equal(accessor(old,ob,ix),accessor(final,fb,ix))
    for clip in old.get('animations',[]):
        for s in clip['samplers']:
            for key in ['input','output']:
                ix=s[key];assert np.array_equal(accessor(old,ob,ix),accessor(final,fb,ix))
    assert changed>0
    print(json.dumps({'file':dest.name,'vertices':vertex_count,'recolored':int(changed),'unchanged_indices_and_animation':True}))
if __name__=='__main__':
    apply(*(Path(p) for p in sys.argv[1:]))

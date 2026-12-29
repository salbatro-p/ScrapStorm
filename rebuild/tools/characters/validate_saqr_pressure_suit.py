"""Ensure a second Saqr art pass changes geometry only, not rig/gait data.
Usage: python validate_saqr_pressure_suit.py old_hero.glb candidate.glb mobile.glb
"""
import sys,json
from pathlib import Path
import numpy as np
from pack_gauntlet_mobile import read_glb,accessor
from pack_actor_mobile import validate
def main(old_path,new_path,mobile_path):
    old,ob=read_glb(old_path);new,nb=read_glb(new_path)
    def nodes(d):return {n['name']:n for n in d['nodes'] if 'authored shell' not in n.get('name','')}
    x,y=nodes(old),nodes(new)
    assert set(x)==set(y)
    def parents(d):
        return {d['nodes'][i]['name']:n['name'] for n in d['nodes'] for i in n.get('children',[]) if 'authored shell' not in d['nodes'][i]['name']}
    assert parents(old)==parents(new)
    for k in x:
        for t,default in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:
            assert np.allclose(x[k].get(t,default),y[k].get(t,default),atol=1e-6),f'changed rig pivot {k} {t}'
    def tracks(d,b):
        t={}
        for clip in d['animations']:
            for channel in clip['channels']:
                sampler=clip['samplers'][channel['sampler']]
                key=(clip['name'],d['nodes'][channel['target']['node']]['name'],channel['target']['path'])
                t[key]=(accessor(d,b,sampler['input']),accessor(d,b,sampler['output']),sampler.get('interpolation','LINEAR'))
        return t
    u,v=tracks(old,ob),tracks(new,nb)
    assert set(u)==set(v)
    for k in u:
        assert u[k][2]==v[k][2],f'changed interpolation {k}'
        for a,b in zip(u[k][:2],v[k][:2]):
            assert a.shape==b.shape and np.allclose(a,b,atol=1e-4),f'changed animation {k}'
    mobile=validate(new_path,mobile_path)
    assert not mobile['failed'],mobile['failed']
    def metrics(doc):
        return {'meshes':len(doc['meshes']),'surfaces':sum(len(m['primitives']) for m in doc['meshes']),'triangles':sum(doc['accessors'][p['indices']]['count']//3 for m in doc['meshes'] for p in m['primitives'])}
    md,_=read_glb(mobile_path)
    result={'joint_count':len(x),'animation_channels_preserved':len(u),'quality_before':metrics(old),'quality_after':metrics(new),'mobile_after':metrics(md),'pack_validation':mobile}
    assert result['quality_after']['triangles']<=result['quality_before']['triangles']
    print(json.dumps(result,indent=2))
if __name__=='__main__':
    if len(sys.argv)!=4:raise SystemExit(__doc__)
    main(*(Path(p) for p in sys.argv[1:]))

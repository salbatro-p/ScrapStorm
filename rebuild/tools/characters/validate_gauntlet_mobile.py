"""Independent array-level validation of an original/packed Saqr GLB pair."""
from pathlib import Path
import argparse, json, io
import numpy as np
from PIL import Image
from pack_gauntlet_mobile import read_glb,accessor,linear_to_srgb

def images(doc,bin):
    out=[]
    for image in doc['images']:
        v=doc['bufferViews'][image['bufferView']]
        pos=v.get('byteOffset',0)
        out.append(np.array(Image.open(io.BytesIO(bin[pos:pos+v['byteLength']])).convert('RGB')))
    return out

def validate(src_path,mobile_path):
    src,a=read_glb(src_path);dst,b=read_glb(mobile_path)
    checks=[]
    def test(condition,label):
        checks.append({'pass':bool(condition),'label':label})
    test(src['nodes']==dst['nodes'],'exact original 22 nodes, transforms, hierarchy and mesh links')
    test(src['scenes']==dst['scenes'] and src.get('scene')==dst.get('scene'),'same scene graph')
    test(len(src['meshes'])==len(dst['meshes'])==11,'eleven articulated meshes')
    test(len(dst['materials'])==2 and dst['materials'][1]==src['materials'][3],'one shared diffuse atlas and exact original amber lens material')
    src_im=images(src,a);d_im=images(dst,b)
    w,pad,slot,atlas_size=128,32,192,384
    test(len(d_im)==1 and d_im[0].shape==(384,384,3) and len(dst['textures'])==1,'single embedded periodic albedo texture; no extra emission/ORM samplers')
    colors=src_im+[np.broadcast_to(linear_to_srgb(src['materials'][3]['pbrMetallicRoughness']['baseColorFactor'][:3]),(128,128,3))]
    img_fail=0
    for i,cell in enumerate(colors):
        x=(i%2)*slot;y=(i//2)*slot
        test(np.array_equal(d_im[0][y:y+slot,x:x+slot],np.pad(cell,((pad,pad),(pad,pad),(0,0)),mode='wrap')),f'pixel exact original base color repeat tile {i}')
    tri_src=tri_dst=0;maxuv=0.0
    for orig,packed in zip(src['meshes'],dst['meshes']):
        count_expected=2 if any(p['material']==3 for p in orig['primitives']) else 1
        test(orig['name']==packed['name'] and len(packed['primitives'])==count_expected,'same mesh identity and expected GPU surfaces '+orig['name'])
        for new in packed['primitives']:
            nattrs=new['attributes'];emit=new['material']==1
            group=[p for p in orig['primitives'] if (p['material']==3)==emit]
            test(bool(group),orig['name']+' correct material split')
            flat_idx=[];base=0;at=0
            for old in group:
                attrs=old['attributes'];v=accessor(src,a,attrs['POSITION']);count=len(v)
                for attr in ['POSITION','NORMAL','COLOR_0']:
                    prev=accessor(src,a,attrs[attr]);next_=accessor(dst,b,nattrs[attr])[at:at+count]
                    test(np.array_equal(prev,next_),orig['name']+' exact '+attr)
                olduv=accessor(src,a,attrs['TEXCOORD_0']);newuv=accessor(dst,b,nattrs['TEXCOORD_0'])[at:at+count]
                mat=old['material'];origin=np.array([(mat%2)*slot+pad,(mat//2)*slot+pad])
                recovered=newuv if emit else (newuv*atlas_size-origin)/w
                err=float(np.max(np.abs(recovered-olduv)));maxuv=max(maxuv,err)
                test(err<4e-7,orig['name']+' affine UVs reversible or unchanged amber UV')
                indices=accessor(src,a,old['indices']).reshape(-1).astype(np.uint32);flat_idx.append(indices+base);base+=count;at+=count;tri_src+=len(indices)//3
            newidx=accessor(dst,b,new['indices']).reshape(-1)
            test(np.array_equal(np.concatenate(flat_idx),newidx),orig['name']+' exact indexed topology')
            tri_dst+=len(newidx)//3
    test(tri_src==tri_dst==19776,'every original triangle retained')
    test(len(src['animations'])==len(dst['animations'])==5,'five original animation clips')
    channels=0
    for old,new in zip(src['animations'],dst['animations']):
        test(old.get('name')==new.get('name') and old['channels']==new['channels'],'exact clip channels '+old['name'])
        channels+=len(old['channels'])
        for i,(a0,b0) in enumerate(zip(old['samplers'],new['samplers'])):
            for k in ['input','output']:
                test(np.array_equal(accessor(src,a,a0[k]),accessor(dst,b,b0[k])),old['name']+' sampler '+str(i)+' '+k)
            test(a0.get('interpolation','LINEAR')==b0.get('interpolation','LINEAR'),old['name']+' interpolation '+str(i))
    return {'checks':len(checks),'passed':sum(c['pass'] for c in checks),'failed':[c['label'] for c in checks if not c['pass']],
            'triangles':tri_dst,'animation_channels':channels,'max_uv_reverse_error':maxuv,'checks_detail':checks}

if __name__=='__main__':
    parser=argparse.ArgumentParser();base=Path(__file__).resolve().parents[2]/'game/assets/characters'
    parser.add_argument('--source',type=Path,default=base/'hero_gauntlet.glb');parser.add_argument('--mobile',type=Path,default=base/'hero_gauntlet_mobile.glb')
    parser.add_argument('--report',type=Path);args=parser.parse_args()
    r=validate(args.source,args.mobile);print(json.dumps({k:v for k,v in r.items() if k!='checks_detail'},indent=2))
    if args.report:args.report.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
    raise SystemExit(1 if r['failed'] else 0)

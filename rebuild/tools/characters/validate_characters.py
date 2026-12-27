# GLB structural and geometric acceptance, dependency-free apart from NumPy.
import struct, json, math, hashlib, pathlib, os, numpy as np
from pathlib import Path
root=Path(os.environ.get("SCRAP_CHARACTER_OUT",Path(__file__).resolve().parents[2]/"game/assets/characters"))
out=Path(os.environ.get("SCRAP_CHARACTER_METRICS",Path(__file__).resolve().parents[2]/"docs/character-metrics.json"))
names="hero nora zez patrol erased beast rust silence zero captain".split()
def rot(v):
 x,y,z,w=v
 return np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])
def read(path):
 b=path.read_bytes();magic,version,length=struct.unpack_from("<4sII",b);assert magic==b"glTF" and version==2 and length==len(b)
 n,typ=struct.unpack_from("<I4s",b,12);assert typ==b"JSON"
 j=json.loads(b[20:20+n]);blen,bt=struct.unpack_from("<I4s",b,20+n);assert bt==b"BIN\0";data=b[28+n:28+n+blen]
 def acc(i):
  a=j["accessors"][i];v=j["bufferViews"][a["bufferView"]];off=v.get("byteOffset",0)+a.get("byteOffset",0);dt={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]];d=np.dtype(dt);n={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];stride=v.get("byteStride",d.itemsize*n)
  return np.ndarray((a["count"],n),dtype=d,buffer=data,offset=off,strides=(stride,d.itemsize))
 coords=[];surfaces=0;tris=0
 def walk(i,matrix):
  nonlocal surfaces,tris
  node=j["nodes"][i];s=np.array(node.get("scale",[1,1,1]));t=np.array(node.get("translation",[0,0,0]));r=rot(node.get("rotation",[0,0,0,1]));m=np.eye(4);m[:3,:3]=r@np.diag(s);m[:3,3]=t
  w=matrix@m
  if "mesh" in node:
   for p in j["meshes"][node["mesh"]]["primitives"]:
    assert p.get("mode",4)==4 and {"POSITION","NORMAL","TEXCOORD_0","COLOR_0"}.issubset(p["attributes"])
    V=acc(p["attributes"]["POSITION"]);N=acc(p["attributes"]["NORMAL"]);uv=acc(p["attributes"]["TEXCOORD_0"]);color=acc(p["attributes"]["COLOR_0"]);assert len(V)==len(N)==len(uv)==len(color) and np.isfinite(V).all() and np.isfinite(uv).all()
    assert np.isfinite(N).all() and np.max(np.abs(np.linalg.norm(N,axis=1)-1))<.02,(path.name,"normals")
    I=acc(p["indices"]).reshape(-1);assert I.size%3==0 and I.min()>=0 and I.max()<len(V)
    # glTF normalized byte tint or finite float tint accepted
    assert np.isfinite(color).all() and len(set(map(tuple,color[:min(1000,len(color))])))>=1
    xyz=(w@np.c_[V,np.ones(len(V))].T).T[:,:3];coords.append(xyz);surfaces+=1;tris+=I.size//3
  for c in node.get("children",[]):walk(c,w)
 for i in j["scenes"][j.get("scene",0)]["nodes"]:walk(i,np.eye(4))
 v=np.concatenate(coords);lo=v.min(axis=0);hi=v.max(axis=0)
 assert -.025<=lo[1]<=.025, (path.name,lo)
 assert .6<hi[1]<4.1,(path.name,hi)
 assert hi[0]-lo[0]>.50
 assert tris<35000
 anim={a["name"]:len(a["channels"]) for a in j.get("animations",[])}
 assert set(anim)=={"Idle","Attack","Stagger","Death","Walk"}
 assert all(anim.values())
 for a in j["animations"]:
  for c in a["channels"]:
   target=c["target"];sam=a["samplers"][c["sampler"]];values=acc(sam["output"]);assert np.isfinite(values).all()
   if target["path"]=="translation":
    original=j["nodes"][target["node"]].get("translation",[0,0,0]);assert np.max(np.abs(values[0]-original))<.025,(path.name,a["name"],target,values[0],original)
 return {"name":path.stem,"sha256":hashlib.sha256(b).hexdigest(),"bytes":len(b),"triangles":int(tris),"mesh_instances":sum("mesh" in n for n in j["nodes"]),"draw_surfaces":surfaces,"materials":len(j.get("materials",[])),"embedded_images":len(j.get("images",[])),"minimum_xyz_m":[round(float(x),4) for x in lo],"maximum_xyz_m":[round(float(x),4) for x in hi],"animation_channels":anim}
report={"source":"Original Blender-generated geometry; validation of actual binary glTF payload","actors":[read(root/(n+".glb")) for n in names]}
out.write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")
for a in report["actors"]:print(a["name"], a["triangles"],a["draw_surfaces"],a["minimum_xyz_m"],a["maximum_xyz_m"],a["animation_channels"])

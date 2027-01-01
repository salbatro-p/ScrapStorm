import bpy,bmesh,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
P=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(P/'v103-native-rigid.blend'))
s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update();arm=bpy.data.objects['V102 native body study rig'];plates=[p for p in s.objects if p.name.startswith('V103 rigid')]
metrics={}
for p in plates:
 owner=p.name.split('rigid ',1)[1];m=p.data
 # Build a shared-position welded face graph without touching original UV splits.
 V=np.array([v.co[:]for v in m.vertices]);_,inv=np.unique(np.round(V,6),axis=0,return_inverse=True)
 face_edges={}
 for f in m.polygons:
  vs=[inv[i]for i in f.vertices]
  for a,b in zip(vs,vs[1:]+vs[:1]):face_edges.setdefault(tuple(sorted((a,b))),[]).append(f.index)
 adjacency=[set()for _ in m.polygons]
 for ff in face_edges.values():
  for f in ff:adjacency[f].update(ff)
 rem=set(range(len(adjacency)));components=[]
 while rem:
  q=[rem.pop()];c=[]
  while q:
   i=q.pop();c.append(i);a=adjacency[i]&rem;rem-=a;q.extend(a)
  components.append(c)
 remove=set(i for c in components if len(c)<max(10,int(len(adjacency)*.012)) for i in c)
 bm=bmesh.new();bm.from_mesh(m);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index in remove],context='FACES');bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.to_mesh(m);bm.free();m.update()
 # Actual mechanical ownership: use object/bone parenting, not skinning
 # copied vertex attributes. Native thickness stays rigid in object space.
 p.modifiers.remove(p.modifiers['Rigid owner']);world=p.matrix_world.copy();p.parent=arm;p.parent_type='BONE';p.parent_bone=owner;p.matrix_world=world
 p.name='V104 rigid '+owner
 metrics[p.name]={'faces':len(m.polygons),'discarded_micro_faces':len(remove),'retained_components':sum(len(c)>=max(10,int(len(adjacency)*.012))for c in components)}
 # smooth jagged outline selectively, use welded logical boundary locations
 V=np.array([v.co[:]for v in m.vertices]);U,inv=np.unique(np.round(V,6),axis=0,return_inverse=True)
 ed={}
 for f in m.polygons:
  vv=[inv[i]for i in f.vertices]
  for a,b in zip(vv,vv[1:]+vv[:1]):ed[tuple(sorted((a,b)))]=ed.get(tuple(sorted((a,b))),0)+1
 neighbors={}
 for (a,b),count in ed.items():
  if count==1 and a!=b:neighbors.setdefault(a,set()).add(b);neighbors.setdefault(b,set()).add(a)
 old=U.copy()
 for _ in range(3):
  Q=U.copy()
  for i,ns in neighbors.items():
   if len(ns)==2:Q[i]=U[i]*.6+np.mean(U[list(ns)],axis=0)*.4
  U=Q
 delta=U-old;length=np.linalg.norm(delta,axis=1);U=old+delta*np.minimum(1,.004/np.maximum(length,1e-12))[:,None]
 for v in m.vertices:v.co=U[inv[v.index]]
 m.update();be=p.modifiers.new('Manufactured edge radius','BEVEL');be.width=.0007;be.segments=2
# Independent world-space transformed edge measurement using base mesh only.
rows=[];rest={}
for p in plates:
 v=np.array([x.co[:]for x in p.data.vertices]);e=np.array([x.vertices[:]for x in p.data.edges]);rest[p.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
for frame in range(0,49,3):
 s.frame_set(frame);bpy.context.view_layer.update();worst=0;owner_err=0
 for p in plates:
  V,E,d=rest[p.name];w=np.asarray(p.matrix_world);Q=V@w[:3,:3].T+w[:3,3];D=np.linalg.norm(Q[E[:,1]]-Q[E[:,0]],axis=1);worst=max(worst,float(np.max(abs(D-d))));owner_err=max(owner_err,float(np.max(abs(w[:3,:3].T@w[:3,:3]-np.eye(3)))))
 rows.append({'frame':frame,'max_rigid_world_edge_delta_m':worst,'max_transform_orthogonality_error':owner_err})
for frame in [0,12,24,36]:
 s.frame_set(frame);s.render.filepath=str(P/f'v104-pose-{frame}.png');bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v104-native-rigid.blend'))
(P/'v104-metrics.json').write_text(json.dumps({'plates':metrics,'pose_samples':rows,'max_rigid_edge_delta_m':max(r['max_rigid_world_edge_delta_m']for r in rows),'art_accepted':False},indent=2))

"""Sculpted shoulder and hip transition casing. Fitted to actual original
native body positions, distinct independent moving regions. Static only."""
from mathutils.bvhtree import BVHTree
# Use real native casing surface as the reference. The shoulder silhouette
# has a broad swept raised flange, not an extra floating pad.
B8=BVHTree.FromPolygons([Vector(v)for v in Q2],F.tolist(),all_triangles=False)
def panel(name,fn,nu,nv,joint,ma,other,mmfn):
 pts=[Vector(fn(i/(nv-1),j/(nu-1)))for i in range(nv)for j in range(nu)]
 faces=[];ms=[]
 for i in range(nv-1):
  for j in range(nu-1):
   a=i*nu+j;faces.append((a,a+1,a+nu+1,a+nu));ms.append(mmfn((i+.5)/(nv-1),(j+.5)/(nu-1)))
 ob=A.mesh(name,pts,faces,ma,joint,True);ob.data.materials.append(A.M[other])
 for p,k in zip(ob.data.polygons,ms):p.material_index=k
 m=ob.modifiers.new('Real closed armor gauge','SOLIDIFY');m.thickness=.004;m.offset=-1
 return ob
backfit={}
for sgn,s in [(-1,'L'),(1,'R')]:
 hit=0;near=0
 # Curved cap spanning anterior-to-posterior side and shaped from the arm
 # joint position at the shoulder, not a generic cylinder.
 center=Vector((sgn*.249,0,1.38))
 def shoulder(u,v):
  global hit,near
  phi=.40+1.25*u;t=(-1.13+2.26*v)
  d=Vector((sgn*sin(phi)*cos(t),sin(phi)*sin(t),cos(phi)))
  q,n,k,dist=B8.ray_cast(center+d*.30,-d,.26)
  if q is None:q,n,k,dist=B8.find_nearest(center+d*.10);near+=1
  else:hit+=1
  # stable formed shell, thicker outer rim and flatter major face
  val=.013+.018*sin(pi*u)*sin(pi*v)+.006*cos(2*pi*v)**2
  return q+d*val
 panel('V88B articulated swept shoulder cover '+s,shoulder,38,36,nodes['Arm.'+s],'V87 rescue ivory ceramic','V87 brushed titanium',lambda u,v:int(v<.07 or v>.93 or u>.89))
 backfit['shoulder_'+s]={'ray_hits':hit,'nearest':near}
# Four wide mechanically layered torso bands with physical beveled edges,
# arranged in the gap above the hip joint. The band position is fitted from
# the anatomical contour below the chest; no gameplay collision change.
for k in range(3):
 hit=0;near=0
 def abdomen(u,v):
  global hit,near
  t=-.15*pi+1.3*pi*v;z=.995+.040*k+.030*u-.018*cos(t)**2
  d=Vector((cos(t),sin(t),0));c=Vector((0,0,z))
  # sample from inside to outside, avoiding unconnected outer components.
  q,n,idx,dist=B8.ray_cast(c,d,.27)
  if q is None:q,n,idx,dist=B8.find_nearest(c+d*.12);near+=1
  else:hit+=1
  return q+d*(.012+.004*sin(pi*u))
 panel('V88B overlapped flexible ventral casing '+str(k),abdomen,100,10,torso,'V87 petrol enamel','V87 brushed titanium',lambda u,v:int(u>.83))
 backfit['abdomen_'+str(k)]={'ray_hits':hit,'nearest':near}
result['v88b_transition_shell_fit']=backfit
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))

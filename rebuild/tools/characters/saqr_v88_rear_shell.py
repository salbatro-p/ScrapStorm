"""Continuous measured backplate sculpt, a closed housing attached to
the Torso pivot with joint clearance. Closed actual contour, not patches."""
from mathutils.bvhtree import BVHTree
Ftor=F[face_zone==names.index('Torso')]
bv=BVHTree.FromPolygons([Vector(p)for p in Q2],Ftor.tolist(),all_triangles=False)
ny,nx=48,70
X=np.zeros((ny,nx));Z=X.copy();Y=X.copy();hit=miss=0
for i in range(ny):
 u=i/(ny-1);width=np.interp(u,[0,.18,.46,.75,1],[.055,.112,.169,.174,.085])
 for j in range(nx):
  v=j/(nx-1)*2-1;x=width*v;z=1.075+.343*u-.021*v*v
  p,n,k,d=bv.ray_cast(Vector((x,-.65,z)),Vector((0,1,0)),.9)
  X[i,j]=x;Z[i,j]=z
  if p is None:
   miss+=1
   # measured nearby torso surface only (no synthetic reference)
   q,n,k,d=bv.find_nearest(Vector((x,-.13,z)));Y[i,j]=q.y-.014
  else:hit+=1;Y[i,j]=p.y-.014
# Smooth broad ridge pressure shell, preserve measured outward clearance.
required=Y.copy()
for _ in range(10):
 q=Y.copy();q[1:-1,1:-1]=(Y[1:-1,1:-1]*4+Y[:-2,1:-1]+Y[2:,1:-1]+Y[1:-1,:-2]+Y[1:-1,2:])/8;Y=np.minimum(required,q)
for i in range(ny):
 u=i/(ny-1)
 for j in range(nx):
  v=j/(nx-1)*2-1
  Y[i,j]-=.012+.029*np.exp(-(v/.42)**2)*sin(pi*u)**.65
  # physically inset vent channels, confined to the actual housing envelope
  stripe=np.exp(-((abs(v)-.54)/.085)**2)
  Y[i,j]+=.0035*stripe*(.5+.5*cos(u*44*pi))*sin(pi*u)
# closed shell with continuous fused material regions.
verts=[(X[i,j],Y[i,j]+.007*side,Z[i,j])for side in [0,1]for i in range(ny)for j in range(nx)]
L=ny*nx;faces=[];materials=[]
for side in [0,1]:
 for i in range(ny-1):
  for j in range(nx-1):
   a=side*L+i*nx+j;f=(a,a+1,a+nx+1,a+nx);faces.append(tuple(reversed(f))if side==0 else f)
   u=(i+.5)/(ny-1);v=(j+.5)/(nx-1)*2-1
   materials.append(0 if side else 1 if abs(v)<.12 or (abs(v)>.46 and abs(v)<.62 and .20<u<.83)else 0)
for i in range(ny-1):
 for j in [0,nx-1]:
  a=i*nx+j;faces.append((a,a+nx,a+nx+L,a+L));materials.append(1)
for j in range(nx-1):
 for i in [0,ny-1]:
  a=i*nx+j;faces.append((a,a+1,a+1+L,a+L));materials.append(1)
o=A.mesh('V88 continuous rear cowl with thermal spine',verts,faces,'V87 petrol enamel',torso,True)
o.data.materials.append(A.M['V87 brushed titanium'])
for p,k in zip(o.data.polygons,materials):p.material_index=k
for side in [-1,1]:
 for i in range(6,ny-7,max(3,ny//8)):
  pts=[]
  for j in range(nx//2+side*7,nx//2+side*18,side):
   pts.append((float(X[i,j]),float(Y[i,j]-.002),float(Z[i,j])))
  A.tube('V88 sculpted status rail segment',pts,.0026,'V87 flex elastomer',torso,8)
for i in [int(ny*t) for t in (.30,.44,.58,.72)]:
 j=nx//2;pts=[(float(X[k,j]),float(Y[k,j]-.002),float(Z[k,j]))for k in range(i,i+3)]
 A.tube('V88 embedded rear status indicator',pts,.003,'Amber spark',torso,8)
result['v88_back_shell_fit']={'ray_hits':hit,'nearest_surface_fallbacks':miss,'size':[ny,nx],'minimum_outward_delta_m':float(np.min(required-Y)),'triangles':int(2*sum(len(f)-2 for f in faces)/2),'scope':'static native torso fit only; moving shell/body clearance unproven'}
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))

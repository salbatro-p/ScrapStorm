"""V87C continuous anatomical body with a single sculpted pressure-shell plate.
Separate art candidate, native exact animation hierarchy retained."""
import os
from pathlib import Path
here=Path(__file__).resolve().parent
source=(here/'build_saqr_v87b_continuous_shell.py').read_text()
# The direct code driver builds V87B in the same script context; insert new
# physical shell immediately before its multi-material consolidation.
insert="""
# Sculpt one coherent front thorax shell from the actual mapped chest.
# This is a new outer body panel: neutral anatomical shape is only a fitted
# substrate, not a human torso in painted spandex.
from mathutils.bvhtree import BVHTree
qt=np.array(Q2)
ft=F[face_zone==names.index('Torso')]
bv=BVHTree.FromPolygons([Vector(v) for v in qt],ft.tolist(),all_triangles=False)
plate_vs=[];plate_fs=[];front_samples=0;front_miss=0
ny=58;nx=84
# Designed pressure shell composed of broad facets and continuous curved
# shoulders, cropped below joint apex so the arm can rotate independently.
def hull(u,v):
 z=1.087+.340*u
 width=np.interp(u,[0,.12,.30,.55,.78,.90,1],[.101,.148,.183,.199,.188,.145,.093])
 x=(v*2-1)*width
 return x,z
# For each row author a planar-ish central envelope, fit actual skin max.
required=np.zeros((ny,nx));X=np.zeros_like(required);Z=np.zeros_like(required)
for i in range(ny):
 for j in range(nx):
  u=i/(ny-1);v=j/(nx-1);x,z=hull(u,v);X[i,j]=x;Z[i,j]=z
  p,n,idx,dist=bv.ray_cast(Vector((x,.55,z)),Vector((0,-1,0)),.75)
  if p is None:front_miss+=1;required[i,j]=.08
  else:front_samples+=1;required[i,j]=p.y+.012
# Conservative smoothly varying 2D envelope; flatten the center relative to
# the source pectoral peaks while preserving an actual tight outer boundary.
def moving_max(a,r,axis):
 q=a.copy()
 for k in range(1,r+1):
  if axis==0:q[k:]=np.maximum(q[k:],a[:-k]);q[:-k]=np.maximum(q[:-k],a[k:])
  else:q[:,k:]=np.maximum(q[:,k:],a[:,:-k]);q[:,:-k]=np.maximum(q[:,:-k],a[:,k:])
 return q
env=moving_max(required,7,1);env=moving_max(env,3,0)
for i in range(ny):
 row=env[i];top=max(row)
 rel=(np.linspace(-1,1,nx))**4
 # broad flat sternum and tapered lateral chamfer, no anatomical pectoral bulges.
 env[i]=np.maximum(row,top-.050*rel)
for _ in range(8):
 q=env.copy()
 q[1:-1,1:-1]=(env[1:-1,1:-1]*4+env[:-2,1:-1]+env[2:,1:-1]+env[1:-1,:-2]+env[1:-1,2:])/8
 env=np.maximum(required,q)
# Central keyway is carved into the shell while retaining a safe gap.
for i in range(ny):
 u=i/(ny-1)
 for j in range(nx):
  v=j/(nx-1);x,z=X[i,j],Z[i,j]
  ridge=.004*np.sin(pi*u)*np.sin(pi*v)
  groove=.004*np.exp(-((x/.017)**4))*ss((u-.18)/.15)*ss((.92-u)/.15)
  env[i,j]=max(required[i,j]+.003,env[i,j]+ridge-groove)
# Closed thin shell: inner face sits 6mm inside but still outside underlying
# skin where a direct ray hit; actual exterior panel uses real bevel contour.
for side in [0,1]:
 for i in range(ny):
  for j in range(nx):
   u=i/(ny-1);v=j/(nx-1);x,z=X[i,j],Z[i,j]
   rim=ss(min(u,1-u)*13)*ss(min(v,1-v)*13)
   y=env[i,j]-.006*side-.004*(1-rim)
   plate_vs.append((x,y,z))
L=ny*nx
for side in range(2):
 for i in range(ny-1):
  for j in range(nx-1):
   a=side*L+i*nx+j;f=(a,a+1,a+nx+1,a+nx);plate_fs.append(f if side==0 else tuple(reversed(f)))
for i in range(ny-1):
 for j in [0,nx-1]:
  a=i*nx+j;plate_fs.append((a,a+nx,a+nx+L,a+L))
for j in range(nx-1):
 for i in [0,ny-1]:
  a=i*nx+j;plate_fs.append((a,a+1,a+1+L,a+L))
o=A.mesh('Structural monocoque faceted thorax shell',plate_vs,plate_fs,'V87 rescue ivory ceramic',torso,True)
# Original grounded industrial status strip integrated in the shell's keyway.
for side in [-1,1]:
 pts=[]
 for i in range(15,43):
  j=nx//2+side*3
  pts.append((float(X[i,j]),float(env[i,j]+.0025),float(Z[i,j])))
 A.tube('Embedded narrow energy indicator',pts,.0032,'Amber spark',torso,8)
# Side seam follows same surface, not floating decorative pieces.
for side in [-1,1]:
 pts=[]
 for i in range(7,52):
  u=i/(ny-1);j=int((.5+side*(.35-.07*np.sin(pi*u)))*(nx-1))
  pts.append((float(X[i,j]),float(env[i,j]+.002),float(Z[i,j])))
 A.tube('Continuous dark pressure seal seam',pts,.0025,'V87 flex elastomer',torso,8)
# Internal ventral shell is an actual smooth armored textile collar on the
# abdomen; preserve hip motion, no change to collider or damage.
for width,z in [(.142,1.01),(.152,1.055)]:
 pts=[(x,.116+.013*np.sqrt(max(0,1-(x/width)**2)),z+.013*(x/width)**2)for x in np.linspace(-width,width,50)]
 A.tube('Low profile abdominal pressure seam',pts,.003,'V87 brushed titanium',torso,8)
result['structural_chest_fit']={'ray_hits':front_samples,'ray_misses':front_miss,'outer_surface_vertices':L,'min_exterior_offset_to_ray_surface_m':float(np.min(env-required+.012)),'max_exterior_offset_to_ray_surface_m':float(np.max(env-required+.012))}
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))
"""
# The B driver injects its own Python 'insert' into the underlying script.
# Prepend our geometry in its exact insertion string.
needle="insert='''def multi_consolidate():"
assert needle in source
source=source.replace(needle,"insert="+repr(insert)+"+'''def multi_consolidate():")
exec(compile(source,str(here/'build_saqr_v87b_continuous_shell.py'),'exec'),{'__file__':str(here/'build_saqr_v87b_continuous_shell.py'),'__name__':'__main__'})

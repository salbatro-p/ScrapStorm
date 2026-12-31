"""New independent industrial chassis shell. Use the actual native body envelope,
replace old cosmetic thorax/head/pelvis shells, preserve rig and all gameplay.
Insert before consolidation. Fictional robot art only."""
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import math,numpy as np
# Keep limbs and exact joints; remove old torso and head plates, not merely overlay more.
removed=[]
for ob in list(A.CUR.objects):
 if ob.type!='MESH':continue
 if ob.parent==head or (ob.parent==torso and (ob.name.startswith(('V87D low-poly','V88 continuous rear','V88 sculpted status','V88 embedded rear','V88B overlapped','Embedded narrow','Continuous dark pressure','Low profile abdominal','Connected anatomical monocoque Torso')))) or (ob.parent==R and ob.name.startswith('Connected anatomical monocoque Root')):
  removed.append(ob.name);bpy.data.objects.remove(ob,do_unlink=True)
A.paint('V89 graphite forged chassis','27373F',.47,.32,grain=True)
A.paint('V89 dusky petrol enamel','395C60',.41,.36,grain=True)
A.paint('V89 ceramic titanium','819296',.34,.40,grain=True)
A.paint('V89 obsidian pressure gasket','17262C',.04,.73,grain=True)
# Direct fitted chassis envelope, preserving each ring's independent minimum clearance.
BV=BVHTree.FromPolygons([Vector(v)for v in Q2],F.tolist(),all_triangles=False)
def hull(name,joint,zlo,zhi,rings,material,na=100,nz=33):
 zs=np.linspace(zlo,zhi,nz);angs=np.linspace(0,2*pi,na,endpoint=False)
 radial=np.zeros((nz,na));need=np.zeros_like(radial);mask=np.zeros_like(radial,dtype=bool)
 for i,z in enumerate(zs):
  u=(z-zlo)/(zhi-zlo);rx=np.interp(u,[x[0]for x in rings],[x[1]for x in rings]);ry=np.interp(u,[x[0]for x in rings],[x[2]for x in rings]);cy=np.interp(u,[x[0]for x in rings],[x[3]for x in rings])
  for k,a in enumerate(angs):
   dir=Vector((cos(a),sin(a),0));c=Vector((0,cy,z))
   # superellipse with flattened manufactured bevel planes
   designed=((abs(cos(a))/max(rx,.001))**3.5+(abs(sin(a))/max(ry,.001))**3.5)**(-1/3.5)
   q,n,idx,d=BV.ray_cast(c,dir,.50)
   if q is not None and d<.36:need[i,k]=d+.008;mask[i,k]=True
   radial[i,k]=max(designed,need[i,k])
 for _ in range(8):
  q=radial.copy();q[1:-1]=(radial[1:-1]*4+radial[:-2]+radial[2:]+np.roll(radial[1:-1],1,1)+np.roll(radial[1:-1],-1,1))/8;radial=np.maximum(need,q)
 vert=[];fs=[];cols=[]
 for i,z in enumerate(zs):
  u=(z-zlo)/(zhi-zlo);cy=np.interp(u,[x[0]for x in rings],[x[3]for x in rings])
  for k,a in enumerate(angs):vert.append((radial[i,k]*cos(a),cy+radial[i,k]*sin(a),z))
 for i in range(nz-1):
  u=(i+.5)/(nz-1)
  for k,a in enumerate(angs):
   p=i*na+k;fs.append((p,i*na+(k+1)%na,(i+1)*na+(k+1)%na,p+na))
   # broad continuous regional material, not random patchwork.
   front=sin(a)
   cols.append(1 if u>.80 and abs(front)<.75 else 2 if u<.13 or u>.94 else 0)
 o=A.mesh(name,vert,fs,material,joint,True);o.data.materials.append(A.M['V89 ceramic titanium']);o.data.materials.append(A.M['V89 obsidian pressure gasket'])
 for p,c in zip(o.data.polygons,cols):p.material_index=c
 sm=o.modifiers.new('True armor wall','SOLIDIFY');sm.thickness=.007;sm.offset=-1
 return {'object':o,'radius':radial,'zs':zs,'angles':angs,'hits':int(mask.sum()),'misses':int((~mask).sum()),'min_exterior_offset':float((radial-need)[mask].min()+.008)}
ch=hull('V89F continuous industrial thorax',torso,1.030,1.456,[(0,.135,.106,0),(.10,.157,.113,0),(.35,.169,.132,.004),(.58,.190,.153,.007),(.78,.207,.148,.002),(.90,.202,.135,-.003),(1,.105,.078,-.002)],'V89 dusky petrol enamel',112,58)
# Narrow pelvic center case moving with Root, hip articulation kept separate.
hip=hull('V89F closed pelvic chassis',R,.835,1.027,[(0,.104,.090,0),(.13,.138,.120,0),(.43,.169,.128,-.002),(.78,.167,.119,0),(1,.133,.101,0)],'V89 graphite forged chassis',96,31)
# Neck sealing ring: deliberately not a stack of arbitrary decorative parts.
A.shell('V89F joint throat seal',[(1.420,.072,.065,0,.0),(1.447,.083,.078,0,.0),(1.471,.071,.069,0,.0),(1.505,.066,.061,0,.0),(1.528,.060,.055,0,.0)],'V89 obsidian pressure gasket',torso,80,.83,True)
# Integrated facial volume measured from head rest joint; distinct angular cheek planes
# and broad single recessed optical window. Actual molded geometric depression.
def headform(u,a):
 z=1.480+.347*u
 w=np.interp(u,[0,.11,.22,.36,.56,.76,.90,1],[.073,.099,.120,.139,.145,.142,.122,.083])
 depth=np.interp(u,[0,.11,.22,.36,.56,.76,.90,1],[.064,.086,.114,.143,.153,.148,.121,.075])
 x=w*math.copysign(abs(cos(a))**.55,cos(a));y=depth*math.copysign(abs(sin(a))**.50,sin(a))-.023*u
 front=max(0,sin(a));mid=.60+.045*abs(x)/.145
 # wide planar optical cavity under distinct brow/sculpted chin
 band=abs(u-mid)<.080 and front>.35
 y+=front*.027*np.exp(-((u-.30)/.17)**2)
 y-=front*.016*np.exp(-((u-mid)/.075)**6)
 return (x,y,z),band
na=128;nu=81;v=[];f=[];mm=[]
for i in range(nu):
 for j in range(na):v.append(headform(i/(nu-1),2*pi*j/na)[0])
for i in range(nu-1):
 for j in range(na):
  q=i*na+j;f.append((q,i*na+(j+1)%na,(i+1)*na+(j+1)%na,q+na));u=(i+.5)/(nu-1);a=2*pi*(j+.5)/na
  _,band=headform(u,a);mm.append(1 if band else 2 if u<.21 or u>.92 else 0)
f.extend([tuple(reversed(range(na))),tuple((nu-1)*na+j for j in range(na))]);mm.extend([2,2])
o=A.mesh('V89F monolithic angular optical helmet',v,f,'V89 graphite forged chassis',head,True)
o.data.materials.append(A.M['Dark glass']);o.data.materials.append(A.M['V89 ceramic titanium'])
for p,i in zip(o.data.polygons,mm):p.material_index=i
# Narrow single real amber visor slit, visibly distinct from twin cartoon eyes.
pts=[]
for a in np.linspace(.43,pi-.43,64):
 x,y,z=headform(.61+.033*abs(cos(a)),a)[0];pts.append((x,y+.003,z))
A.tube('V89F continuous recessed optical readout',pts,.0024,'Amber spark',head,8)
# load-bearing upper torso framing rather than a pasted white chest slab
for sign in (-1,1):
 pts=[]
 for i in range(9,51):
  u=i/(len(ch['zs'])-1);a=pi/2-sign*(.52+.13*sin(pi*u))
  j=int(round(a/(2*pi)*len(ch['angles'])))%len(ch['angles']);r=float(ch['radius'][i,j])+.002
  pts.append((r*cos(a),r*sin(a)+.004,float(ch['zs'][i])))
 A.tube('V89F pressure seam continuation '+str(sign),pts,.0028,'V89 obsidian pressure gasket',torso,8)
# Small physical inset status instrument, not an entire white panel.
for z,wid in [(1.31,.058),(1.29,.045)]:
 i=int(np.argmin(abs(ch['zs']-z)));r=float(ch['radius'][i,len(ch['angles'])//4])
 A.tube('V89F recessed chest state indicator',[(x,r+.004-.008*(x/wid)**2,z)for x in np.linspace(-wid,wid,30)],.0024,'Amber spark',torso,8)
result['v89f_chassis']={'removed_old_objects':removed,'thorax_hits':ch['hits'],'thorax_misses':ch['misses'],'pelvis_hits':hip['hits'],'pelvis_misses':hip['misses'],'thorax_min_sample_offset_m':ch['min_exterior_offset'],'pelvis_min_sample_offset_m':hip['min_exterior_offset'],'scope':'static envelope only; live shell clearance and artistic quality unverified'}
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))

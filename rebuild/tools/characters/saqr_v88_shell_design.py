"""V88 independent sculptural hard-surface head and rear casing.
Executed in original anatomical builder's coordinate context.
No weapon or gameplay hardware. All shapes fictional and original."""
import numpy as np
from mathutils.bvhtree import BVHTree
# Tapered crown and angular jaw; front/rear different rather than spherical.
def faceted_helmet(u,v):
 t=2*pi*v
 z=1.508+.313*u
 levels=[0,.10,.22,.36,.52,.68,.82,.94,1]
 width=np.interp(u,levels,[.052,.083,.112,.130,.143,.141,.116,.076,.022])
 depth=np.interp(u,levels,[.056,.088,.112,.142,.151,.147,.132,.098,.026])
 x=width*math.copysign(abs(cos(t))**.74,cos(t))
 front=max(0,sin(t));rear=max(0,-sin(t))
 y=depth*math.copysign(abs(sin(t))**.72,sin(t))-.021*u
 # Swept angular cheek and short forward brow roof. No round visor toy.
 y+=.022*front*np.exp(-((u-.28)/.16)**2)*(1-.46*abs(cos(t)))
 y+=.020*front*np.exp(-((u-.66)/.085)**2)
 y-=.011*rear*np.exp(-((u-.80)/.20)**2)
 center=.57+.082*abs(cos(t))
 band=front>.48 and abs(u-center)<.043
 y-=.012*float(band)*front
 return (x,y,z),band
nu=160;nv=77
vs=[faceted_helmet(i/(nv-1),j/nu)[0]for i in range(nv)for j in range(nu)];ff=[];mm=[]
for i in range(nv-1):
 for j in range(nu):
  k=(j+1)%nu;ff.append((i*nu+j,i*nu+k,(i+1)*nu+k,(i+1)*nu+j))
  u=(i+.5)/(nv-1);t=(j+.5)/nu;_,band=faceted_helmet(u,t)
  mm.append(1 if band else 2 if u<.20 or (.45<u<.78 and sin(2*pi*t)<-.52) else 0)
ff.extend([tuple(range(nu-1,-1,-1)),tuple((nv-1)*nu+j for j in range(nu))]);mm.extend([2,0])
h=A.mesh('V88 falcon cranial monocoque',vs,ff,'V87 petrol enamel',head,True)
for k in ['Dark glass','V87 brushed titanium']:h.data.materials.append(A.M[k])
for p,k in zip(h.data.polygons,mm):p.material_index=k
# Actual embedded, narrow scan optic + angled brow silhouette.
for lo,hi in [(.102,.225),(.275,.398)]:
 pts=[]
 for t in np.linspace(lo,hi,54):
  u=.57+.082*abs(cos(2*pi*t));p,_=faceted_helmet(u,t);pts.append((p[0],p[1]+.0025,p[2]))
 A.tube('V88 recessed angular amber optical slit',pts,.0023,'Amber spark',head,8)
# Thin swept face panel side edges follow same cranial surface.
for lo,hi in [(.02,.105),(.395,.48)]:
 pts=[]
 for t in np.linspace(lo,hi,36):
  p,_=faceted_helmet(.40+.13*np.sin(2*pi*t),t);pts.append((p[0],p[1]+.002,p[2]))
 A.tube('V88 integrated facial casing seam',pts,.0022,'V87 flex elastomer',head,8)

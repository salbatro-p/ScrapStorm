"""V87B cohesive hard-surface iteration: preserve loaded CC0 mapped anatomy while
joining material regions into one continuous mesh per legacy moving joint,
change physical silhouette and replace exposed anatomical toes with a
smooth closed industrial boot. Independent source study."""
import os,sys
from pathlib import Path
here=Path(__file__).resolve().parent
source=(here/'build_saqr_v87_anatomical_shell.py').read_text()
# Physical contour: keep underlying source landmarks but replace soft rounded
# chest/fat-like waist with planar monocoque in forward-facing region.
prefix="""# Sculpt actual mapped contours before normals are calculated.
torso_weight=W[:,names.index('Torso')]
root_weight=W[:,names.index('Root')]
x,y,z=Q.T
def ss(q):
 q=np.clip(q,0,1);return q*q*(3-2*q)
chest=torso_weight*ss((y-.028)/.07)*ss((z-1.07)/.15)*ss((1.46-z)/.09)*ss((.225-abs(x))/.075)
# Central sternum rises, lateral shell falls away in two physically smooth planes.
front_plane=.144+.029*np.exp(-((z-1.29)/.14)**2)-.054*(abs(x)/.24)**2
Q[:,1]=y*(1-.82*chest)+front_plane*.82*chest
waist=(torso_weight+root_weight)*np.exp(-((z-.99)/.155)**2)
Q[:,0]*=1-.095*waist
Q[:,1]*=1-.10*waist
# Source legs retain actual anatomical form but have a more athletic proportion.
leg_weight=sum(W[:,names.index(k)] for k in names if k.startswith(('Leg.','Shin.')))
for s in ['L','R']:
 k=names.index('Leg.'+s);h=names.index('Shin.'+s);w=W[:,k]+W[:,h]
 center=np.sign(x)*(.108+.025*np.clip((.86-z)/.75,0,1))
 Q[:,0]=Q[:,0]*(1-.08*w)+center*.08*w
"""
source=source.replace('# Calculate a consistent outward normal',prefix+'\n# Calculate a consistent outward normal')
source=source.replace('rel[use]=.009+.034*upper+.018*front*upper*(1-central)-.009*seam*upper','rel[use]=.007+.018*upper+.009*front*upper*(1-central)-.006*seam*upper')
source=source.replace('rel[use]=.018;mode[use]=np.where(abs(x)>.10,2,0)','rel[use]=.012;mode[use]=np.where(abs(x)>.06,2,0)')
source=source.replace('rel[use]=.008+shell*(.021+.016*front+.010*outside)','rel[use]=.007+shell*(.015+.010*front+.008*outside)')
source=source.replace('rel[use]+=.018*shell*outside','rel[use]+=.012*shell*outside')
# One true contiguous per-joint surface, not separate color pieces with
# duplicate boundary walls. Only joint boundaries have inward shell walls.
a=source.index('made=0;covered=0;patches=[]');b=source.index('# Helmet:',a)
source=source[:a]+'''made=0;covered=0;patches=[]
for k,name in enumerate(names):
 if name=='Head':continue
 take=np.where(face_zone==k)[0]
 if not len(take):continue
 f=F[take];covered+=len(f)
 if name.startswith('Foot.'):continue
 inds=np.unique(f);idx={v:i for i,v in enumerate(inds)}
 o=A.mesh('Connected anatomical monocoque '+name,Q2[inds].tolist(),[[idx[v] for v in row] for row in f],mats[0],nodes[name],True)
 for mat in mats[1:]:o.data.materials.append(A.M[mat])
 uv=o.data.uv_layers.active
 for poly,fi in zip(o.data.polygons,take):
  poly.material_index=int(face_color[fi])
  for li,ui in zip(poly.loop_indices,fuv[int(fi)]):uv.data[li].uv=UV[ui]
 mod=o.modifiers.new('Only joint boundary casing walls','SOLIDIFY');mod.thickness=.004;mod.offset=-1
 made+=1;patches.append({'joint':name,'faces':len(f),'vertices':len(inds)})
# Anatomically derived protective outsole and boot: use actual source foot
# segment bounding profile, not exposed toes. Smooth rounded toe and heel and
# closed silhouette; dimensions recorded and ground contact retained.
for s in ['L','R']:
 k=names.index('Foot.'+s);pts=Q2[np.unique(F[face_zone==k])]
 c=targets['Foot.'+s];cx=c[0]
 front=float(pts[:,1].max());rear=float(pts[:,1].min())
 # Limit shape to existing foot/ankle envelope, with room for sole armor.
 cy=(front+rear)/2;ry=min(.171,max(.117,(front-rear)*.51))
 rx=min(.102,max(.071,float(np.max(abs(pts[:,0]-cx)))+.009))
 rings=[(.004,rx*.90,ry*.93,cx,cy),(.019,rx,ry,cx,cy),(.044,rx,ry,cx,cy),(.075,rx*.96,ry*.97,cx,cy),(.101,rx*.83,ry*.74,cx,cy*.83),(.138,rx*.73,.090,cx,c[1]),(.173,rx*.66,.071,cx,c[1])]
 A.shell('Anatomically enclosed boot shell '+s,rings,'V87 petrol enamel',nodes['Foot.'+s],56,.63,True,0)
 A.shell('Contact outsole '+s',rings[:3],'V87 flex elastomer',nodes['Foot.'+s],56,.66,True,0)
''' .replace("s',rings","s,rings")+source[b:]
# Replace original egg silhouette with broad angular continuous face shield,
# ring boundaries define the visor band precisely at the upper brow.
a=source.index('def helmet_func');b=source.index('# Small carefully positioned',a)
new='''def helmet_func(u,v):
 t=2*pi*v;z=1.505+.287*u
 ring=[0,.08,.19,.30,.42,.52,.64,.73,.83,.94,1]
 rad=[.063,.089,.120,.143,.147,.146,.139,.130,.113,.071,.018]
 r=np.interp(u,ring,rad)
 front=max(0,sin(t))
 x=r*math.copysign(abs(cos(t))**.64,cos(t))
 y=(r*.98)*math.copysign(abs(sin(t))**.61,sin(t))-.027*u
 # Sloped visor and a single centrally coherent facial shield.
 y+=front*.015*np.exp(-((u-.32)/.20)**2)
 y+=front*.019*np.exp(-((x/.037)**2))*np.exp(-((u-.36)/.29)**2)
 visor=1 if .445<=u<=.65 and front>.56 else 0
 y-=.012*visor*front
 return (x,y,z),visor
# Exact ring and angular breakpoints: not stair-stepped selection from
# irregular anatomy; optical rim follows continuous molded surface.
nu=144;levels=sorted(set(np.linspace(0,1,62).tolist()+[.445,.65]));nv=len(levels)
hvs=[helmet_func(u,j/nu)[0] for u in levels for j in range(nu)]
hf=[];hm=[]
for i in range(nv-1):
 for j in range(nu):
  q=(j+1)%nu;hf.append((i*nu+j,i*nu+q,(i+1)*nu+q,(i+1)*nu+j));_,band=helmet_func((levels[i]+levels[i+1])/2,(j+.5)/nu);hm.append(1 if band else 2 if levels[i]<.20 else 0)
hf.extend([tuple(range(nu-1,-1,-1)),tuple((nv-1)*nu+j for j in range(nu))]);hm.extend([2,0])
o=A.mesh('Continuous integrated falcon optical helmet',hvs,hf,'V87 rescue ivory ceramic',head,True)
for m in ['Dark glass','V87 petrol enamel']:o.data.materials.append(A.M[m])
for p,k in zip(o.data.polygons,hm):p.material_index=k
for side,lo,hi in [(-1,.11,.225),(1,.275,.39)]:
 pts=[]
 for t in np.linspace(lo,hi,46):
  p,_=helmet_func(.585+.015*abs(cos(2*pi*t)),t);pts.append((p[0],p[1]+.003,p[2]))
 A.tube('Saqr dual amber pressure optic',pts,.0028,'Amber spark',head,9)
'''
# coordinates above front +Y, t .25 center; avoid one-sided optical inserts
source=source[:a]+new+source[b:]
# Multi-material consolidation preserving genuine single-joint mesh geometry
# before packing material categories, with smooth normals across painted borders.
insert='''def multi_consolidate():
 if "Factory paint" not in A.M:
  A.paint("Factory paint","F1F1F1",.24,.49,grain=True)
  A.paint("Factory metal","F1F1F1",.70,.44,grain=True)
  A.paint("Factory textile","F5F5F5",.02,.81,grain=True)
 dg=bpy.context.evaluated_depsgraph_get();groups={}
 for o in [x for x in A.CUR.objects if x.type=='MESH']:
  old=list(o.data.materials)
  new=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)
  pi=[p.material_index for p in new.polygons]
  o.modifiers.clear();o.data=new;new.materials.clear()
  target_idx=[];preserve=[]
  for mat in old:
   nd=mat.node_tree.nodes.get('Principled BSDF');em=nd.inputs['Emission Strength'].default_value
   keep=bool(em>0 or mat.name=='Dark glass');preserve.append(keep)
   target=mat if keep else A.M['Factory metal' if nd.inputs['Metallic'].default_value>.47 else 'Factory textile' if nd.inputs['Roughness'].default_value>.74 else 'Factory paint']
   idx=new.materials.find(target.name)
   if idx<0:new.materials.append(target);idx=len(new.materials)-1
   target_idx.append(idx)
  ca=new.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='CORNER');new.color_attributes.active_color=ca
  for poly,i in zip(new.polygons,pi):
   i=min(i,len(old)-1);poly.material_index=target_idx[i];base=old[i].diffuse_color
   for li in poly.loop_indices:
    vec=new.vertices[new.loops[li].vertex_index].co
    tone=.97+.018*sin(vec.x*22+vec.z*17)+.015*cos(vec.y*29-vec.z*8)
    ca.data[li].color=(1,1,1,1) if preserve[i] else tuple(max(0,min(1,c*tone)) for c in base[:3])+(1,)
  groups.setdefault(o.parent,[]).append(o)
 for parent,group in groups.items():
  bpy.ops.object.select_all(action='DESELECT')
  for o in group:o.select_set(True)
  focus=group[0];bpy.context.view_layer.objects.active=focus
  if len(group)>1:bpy.ops.object.join()
  bpy.context.object.name=(parent.name if parent else 'Static')+' · authored shell'
  ca=bpy.context.object.data.color_attributes.get('Tint')
  if ca:bpy.context.object.data.color_attributes.active_color=ca
A.consolidate=multi_consolidate
'''
source=source.replace("A.export_current('hero','hero')",insert+"\nA.export_current('hero','hero')")
exec(compile(source,str(here/'build_saqr_v87_anatomical_shell.py'),'exec'),{'__file__':str(here/'build_saqr_v87_anatomical_shell.py'),'__name__':'__main__'})

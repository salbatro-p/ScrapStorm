"""Original geometric Foldframe exoskeleton modules. Blender 4.3 -> GLB.
Designed around the existing Saqr ceramic/bronze industrial suit.
All geometry authored by this script, no external/franchise assets.
"""
import bpy, math, os
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
mobile=os.environ.get('FOLD_ARMOR_MOBILE','0')=='1'
out=Path(os.environ["FOLD_ARMOR_OUT"]);out.parent.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'

def rgb_hex(h):
    a=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4 for v in a)+(1.,)
def material(name,col,metal,rough,emit=0):
    m=bpy.data.materials.new(name);m.diffuse_color=rgb_hex(col);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=rgb_hex(col)
    p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
    if emit:p.inputs['Emission Color'].default_value=rgb_hex(col);p.inputs['Emission Strength'].default_value=emit
    return m
m={
 'frame':material('Graphite load frame','26333B',.75,.45),
 'ceramic':material('Warm ceramic enamel','C1B99C',.31,.38),
 'bronze':material('Brushed oxide bronze','8E664B',.82,.37),
 'silver':material('Pinned hinge alloy','84979B',.81,.31),
 'dark':material('Recessed lattice','101B22',.30,.64),
 'amber':material('Amber lock indicator','FFBC66',.06,.31,1.5),
}
def empty(name,parent=None):
    n=bpy.data.objects.new(name,None);scene.collection.objects.link(n);n.parent=parent;return n
def attach(o,name,parent,mat):
    o.name=name;o.parent=parent;o.data.materials.append(m[mat]);return o
def shell(name,outline,depth,center,parent,mat,bevel=.0035):
    # Shape lies in X/Z. Thickness along Blender Y, converted to Godot Z.
    n=len(outline);verts=[(x+center[0],sgn*depth/2+center[1],z+center[2]) for sgn in [-1,1] for x,z in outline]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);scene.collection.objects.link(o);attach(o,name,parent,mat)
    mod=o.modifiers.new('Machined edge radius','BEVEL');mod.width=bevel;mod.segments=1 if mobile else 2
    mod=o.modifiers.new('Weighted hard-surface normals','WEIGHTED_NORMAL')
    return o
def pin(name,center,parent,r=.012,depth=.016,mat='bronze'):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8 if mobile else 12,radius=r,depth=depth,location=center,rotation=(math.pi/2,0,0))
    o=attach(bpy.context.object,name,parent,mat)
    mod=o.modifiers.new('Pin chamfer','BEVEL');mod.width=.002;mod.segments=1 if mobile else 2
    return o
def bolt(name,x,z,y,parent):
    pin(name,(x,y,z),parent,.011,.009,'silver')
    pin(name+' recess',(x,y-.008,z),parent,.005,.006,'dark')
def panel(name,parent,w,h,mirror=1):
    p=empty(name,parent)
    shape=[(-.50*w,-.32*h),(-.35*w,-.50*h),(.30*w,-.50*h),(.50*w,-.22*h),(.46*w,.29*h),(.22*w,.50*h),(-.35*w,.44*h),(-.50*w,.15*h)]
    outline=[(x*mirror,z) for x,z in shape]
    shell(name+' / graphite housing',outline,.036,(0,0,0),p,'frame',.004)
    shell(name+' / bronze boundary',[(x*.86,z*.90) for x,z in outline],.018,(0,-.021,0),p,'bronze',.003)
    shell(name+' / inlaid ceramic',[(x*.74,z*.77) for x,z in outline],.018,(0,-.033,0),p,'ceramic',.003)
    # Indexed, non-repeating vessel motif: inset dark spine and amber indicator.
    stripe=[(-.10*w,-.29*h),(.10*w,-.29*h),(.15*w,.19*h),(0,.30*h),(-.15*w,.19*h)]
    shell(name+' / inset diagnostic',[(x*mirror,z) for x,z in stripe],.006,(0,-.045,0),p,'dark',.0015)
    lens=[(-.038*w,-.20*h),(.040*w,-.20*h),(.078*w,.14*h),(0,.22*h),(-.078*w,.14*h)]
    shell(name+' / lock light',[(x*mirror,z) for x,z in lens],.006,(0,-.049,0),p,'amber',.001)
    for i,(x,z) in enumerate([(-.28*w,-.23*h),(.28*w,-.23*h),(-.24*w,.23*h),(.24*w,.23*h)]):bolt(name+f' / rivet{i}',x*mirror,z,-.048,p)
    # Two pin joints make the parts read as actual folding hardware.
    pin(name+' / pivot block A',(-.28*w,.017,-.35*h),p,.020,.055,'frame')
    pin(name+' / pivot block B',(.28*w,.017,-.35*h),p,.020,.055,'frame')
    return p
rig=empty('FoldframeRig')
for name,w,h,mir in [('Vane_L',.145,.30,-1),('Vane_R',.145,.30,1),('Rail_L',.12,.26,-1),('Rail_R',.12,.26,1),('Collar_L',.12,.17,-1),('Collar_R',.12,.17,1)]:
    panel(name,rig,w,h,mir)
# Bake chamfers first, then join each movable module into one mesh with
# shared material surfaces. Preserve the six articulated pivots. No duplicate
# per-rivet submissions; this is still an unmeasured prototype, not phone FPS.
for module in list(rig.children):
    children=[o for o in module.children if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in children:o.select_set(True)
    bpy.context.view_layer.objects.active=children[0]
    bpy.ops.object.convert(target='MESH')
    children=[o for o in module.children if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in children:o.select_set(True)
    bpy.context.view_layer.objects.active=children[0]
    bpy.ops.object.join()
    bpy.context.object.name=module.name+' / consolidated shell'
    if mobile:
        o=bpy.context.object;data=o.data
        # Two material categories per module: vertex-coloured shell and
        # physically emissive lock indicator. Preserve vertices/outline.
        atlas=bpy.data.materials.get('Foldframe mobile vertex paint')
        if atlas is None:
            atlas=material('Foldframe mobile vertex paint','FFFFFF',.46,.48)
            nodes=atlas.node_tree.nodes;attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='FoldPaint'
            atlas.node_tree.links.new(attr.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
        paint=data.color_attributes.new(name='FoldPaint',type='FLOAT_COLOR',domain='CORNER')
        old=list(data.materials);indices=[]
        for poly in data.polygons:
            current=old[poly.material_index];emissive=current==m['amber']
            indices.append(1 if emissive else 0)
            for li in poly.loop_indices:paint.data[li].color=current.diffuse_color
        data.materials.clear();data.materials.append(atlas);data.materials.append(m['amber'])
        for poly,i in zip(data.polygons,indices):poly.material_index=i

bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
    if o.type=='MESH':o.select_set(True)
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False,export_yup=True,export_apply=True,export_normals=True,export_materials='EXPORT',export_vertex_color='ACTIVE')
print('FOLDFRAME_ASSET',out.stat().st_size,'bytes',len([o for o in bpy.data.objects if o.type=='MESH']),'authored mesh parts')

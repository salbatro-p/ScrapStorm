"""CPU artistic review of exact Godot-emitted mesh/transform data.
Not native Godot screenshots: material/lighting/floor and sky translations
are explicitly approximate. No gameplay, mobile GPU, or frame-rate claim.
Run: blender -b --python render_review_blender.py -- DATA_DIR OUTPUT_DIR [sector]
"""
from __future__ import annotations
import sys
import json
import math
from pathlib import Path
import bpy
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--")+1:]
data_dir = Path(args[0])
out_dir = Path(args[1])
out_dir.mkdir(parents=True, exist_ok=True)
indices = [int(args[2])] if len(args)>2 and args[2].isdigit() else list(range(5))
detail_only = "detail" in args[2:]
C = Matrix.Rotation(math.pi/2,4,"X")

def color_linear(rgb):
    rgb=np.array(rgb[:3],dtype=np.float32)
    return tuple(np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4).tolist()) + (1.,)

def transform(v):
    b = Matrix([[v[0][0],v[1][0],v[2][0],v[3][0]],
                [v[0][1],v[1][1],v[2][1],v[3][1]],
                [v[0][2],v[1][2],v[2][2],v[3][2]],
                [0,0,0,1]])
    return C@b

def fr(x): return x - np.floor(x)
def smoothstep(a,b,x):
    y=np.clip((x-a)/(b-a),0,1)
    return y*y*(3-2*y)
def h21(x,y):
    qx,qy,qz=fr(x*.1031),fr(y*.1031),fr(x*.1031)
    d=qx*(qy+33.33)+qy*(qz+33.33)+qz*(qx+33.33)
    qx,qy,qz=qx+d,qy+d,qz+d
    return fr((qx+qy)*qz)
def noise(x,y):
    a,b=np.floor(x),np.floor(y)
    fx,fy=fr(x),fr(y)
    fx,fy=fx*fx*(3-2*fx),fy*fy*(3-2*fy)
    p=h21(a,b)*(1-fx)+h21(a+1,b)*fx
    q=h21(a,b+1)*(1-fx)+h21(a+1,b+1)*fx
    return p*(1-fy)+q*fy

def floor_image(m,res=1024):
    """Translate the procedural floor's world-space pattern to one review texture."""
    x,z=np.meshgrid(np.linspace(-40,40,res,dtype=np.float32),np.linspace(-40,40,res,dtype=np.float32))
    t, u = x/float(m["tile_scale"]),z/float(m["tile_scale"])
    wear=noise(x*.37,z*.37)*.58+noise(x*3.8,z*3.8)*.30+noise(x*16,z*16)*.12
    salt=h21(np.floor(t),np.floor(u))
    a,b,c=[np.array(color_linear(m[k])[:3],np.float32) for k in ("base","accent","seam")]
    mix=np.clip(wear*.75+salt*.12,0,1)
    col=a+(b-a)*mix[...,None]
    f,g=fr(t),fr(u)
    edge=np.minimum(np.minimum(f,1-f),np.minimum(g,1-g))
    seam=1-smoothstep(.009,.025,edge)
    lip=smoothstep(.016,.029,edge)*(1-smoothstep(.039,.063,edge))
    def blend(v,s):
        nonlocal col
        col=col+(v-col)*s[...,None]
    mode=int(m["style"])
    if mode==0:
        blend(c,seam*.71);col+=lip[...,None]*.015
        avenue=1-smoothstep(6.72,7.02,np.abs(x));col*= (1.01-.29*avenue)[...,None]
        edge_wear=smoothstep(.72,.96,noise(x*2.8,z*2.8));col+=edge_wear[...,None]*.008*b
        groove=1-smoothstep(.014,.032,np.abs(fr(t*5)-.5))
        col*=1-groove[...,None]*.055*(salt>=.68)[...,None]
    elif mode==1:
        rippled=np.sin(z*9.1+np.sin(x*.73)*2.9+noise(x*.7,z*.7)*2.6)
        crust=smoothstep(.38,.72,noise(x*.27,z*.27))
        col*=(.9+rippled*.035+crust*.19)[...,None]
        blend(c,.16*smoothstep(.91,.99,noise(x*13,z*13)))
    elif mode==2:
        q=np.abs(fr(t+u*.59+noise(t*.71,u*.71)*.13)-.5)
        r=np.abs(fr(t*.84-u*1.07+noise(t*.8,u*.8)*.10)-.5)
        d=np.minimum(q,r)
        blend(c,(1-smoothstep(.004,.021,d))*.66)
        col+=(smoothstep(.025,.035,d)*(1-smoothstep(.044,.065,d)))[...,None]*.027
    elif mode==3:
        rp=(1-smoothstep(.035,.1,np.abs(fr(x*3.5+z*.55)-.5))+1-smoothstep(.035,.1,np.abs(fr(x*3.5-z*.55)-.5)))*.5
        col*=(1-.16*rp-.26*smoothstep(.59,.91,noise(x*.22,z*.22)))[...,None]
        blend(c,seam*.85);col+=lip[...,None]*.025
    else:
        q=t+np.floor(u)*.5;bv=fr(q);qedge=np.minimum(np.minimum(bv,1-bv),np.minimum(g,1-g))
        weld=1-smoothstep(.008,.025,qedge);alloy=smoothstep(.42,.8,h21(np.floor(q),np.floor(u)))
        col*=(.88+.24*alloy)[...,None];blend(c,weld*.82)
        col*=(.91+noise(x*1.8,z*.12)*.14)[...,None]
    rgba=np.concatenate((np.clip(col,0,1),np.ones((res,res,1),np.float32)),axis=2).astype(np.float32)
    im=bpy.data.images.new("FloorReviewTexture",width=res,height=res,alpha=True,float_buffer=True)
    im.colorspace_settings.name="Non-Color"
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    return im

def make_material(mid,m):
    mat=bpy.data.materials.new(m.get("name",mid));mat.use_nodes=True
    ns=mat.node_tree.nodes
    ps=ns.get("Principled BSDF")
    if m["type"]=="standard":
        ps.inputs["Base Color"].default_value=color_linear(m["rgba"])
        ps.inputs["Roughness"].default_value=float(m["roughness"])
        ps.inputs["Metallic"].default_value=float(m["metallic"])*.75
        ps.inputs["Emission Color"].default_value=color_linear(m["emission"])
        ps.inputs["Emission Strength"].default_value=float(m["emission_energy"])*.32
        if m.get("vertex_color"):
            vc=ns.new("ShaderNodeVertexColor");vc.layer_name="Col"
            mat.node_tree.links.new(vc.outputs["Color"],ps.inputs["Base Color"])
    elif m["type"]=="floor":
        tex=ns.new("ShaderNodeTexImage");tex.image=floor_image(m)
        mat.node_tree.links.new(tex.outputs["Color"],ps.inputs["Base Color"])
        ps.inputs["Roughness"].default_value=float(m["roughness"])
        ps.inputs["Metallic"].default_value=float(m["metallic"])*.75
    else:
        # Procedural planet shader proxy: projected noise gives continent/cloud
        # separation. It remains exactly the engine-exported spherical geometry.
        tex=ns.new("ShaderNodeTexNoise");tex.inputs["Scale"].default_value=7.4;tex.inputs["Detail"].default_value=4
        ramp=ns.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position=.34;ramp.color_ramp.elements[0].color=color_linear((.08,.24,.40))
        ramp.color_ramp.elements[1].position=.65;ramp.color_ramp.elements[1].color=color_linear((.69,.84,.85))
        el=ramp.color_ramp.elements.new(.48);el.color=color_linear((.16,.34,.45))
        el=ramp.color_ramp.elements.new(.54);el.color=color_linear((.24,.42,.30))
        mat.node_tree.links.new(tex.outputs["Fac"],ramp.inputs[0])
        mat.node_tree.links.new(ramp.outputs[0],ps.inputs["Base Color"])
        mat.node_tree.links.new(ramp.outputs[0],ps.inputs["Emission Color"])
        ps.inputs["Emission Strength"].default_value=.24
        ps.inputs["Roughness"].default_value=.95
    return mat

def mesh_data(mid, surfaces, material):
    vertices,faces,uvs,colors=[],[],[],[]
    for s in surfaces:
        offset=len(vertices)
        vertices.extend(s["vertices"])
        uvs.extend(s["uv"] or [[0,0]]*len(s["vertices"]))
        colors.extend(s.get("colors") or [[1,1,1,1]]*len(s["vertices"]))
        ids=s["indices"]
        faces.extend([(ids[i]+offset, ids[i+2]+offset, ids[i+1]+offset) for i in range(0,len(ids),3)])
    mesh=bpy.data.meshes.new(mid)
    mesh.from_pydata(vertices,[],faces);mesh.update()
    mesh.materials.append(material)
    uv=mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            x,y=uvs[mesh.loops[li].vertex_index]
            uv.data[li].uv=(float(x),1-float(y))
    ca=mesh.color_attributes.new(name="Col",type="FLOAT_COLOR",domain="POINT")
    for i,c in enumerate(colors):
        ca.data[i].color=color_linear(c)
    return mesh

def look_at(o,to):
    o.rotation_euler=(Vector(to)-o.location).to_track_quat("-Z","Y").to_euler()

def add_light(name, loc, target, energy, color, typ="AREA", size=12):
    light=bpy.data.lights.new(name,typ)
    light.color=color_linear(color)[:3]
    light.energy=energy
    if typ=="AREA":light.shape="DISK";light.size=size
    if typ=="SUN":light.angle=math.radians(7.5)
    ob=bpy.data.objects.new(name,light);bpy.context.collection.objects.link(ob);ob.location=loc;look_at(ob,target)
    return ob

def render(index):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data=json.loads((data_dir/f"sector_{index}.json").read_text())
    mats={mid:make_material(mid,m) for mid,m in data["materials"].items()}
    mesh_cache={}
    for entry in data["objects"]:
        if data["materials"][entry["material"]]["type"]=="shaft":
            # GPU additive atmospheric proxy is intentionally omitted from CPU
            # art review. Native WebGL/Godot screenshot remains authoritative.
            continue
        key=(entry["mesh"],entry["material"])
        if key not in mesh_cache:
            mesh_cache[key]=mesh_data(entry["mesh"]+"_"+entry["material"],data["meshes"][entry["mesh"]],mats[entry["material"]])
        ob=bpy.data.objects.new(entry["name"],mesh_cache[key]);bpy.context.collection.objects.link(ob);ob.matrix_world=transform(entry["transform"])
        if any(entry["name"].startswith(k) for k in ("HullBay","TravelRail","CeilingStrip","ShutterPlate","UndersideRib","AmberPanel","PackedHullMaterial_")):
            ob.visible_shadow=False
    for l in data["labels"]:
        curve=bpy.data.curves.new("OriginalWayfinding","FONT");curve.body=l["text"];curve.size=float(l["size"]);curve.align_x="CENTER";curve.align_y="CENTER"
        mat=bpy.data.materials.new("Label");mat.diffuse_color=color_linear(l["color"]);mat.use_nodes=True
        p=mat.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=color_linear(l["color"]);p.inputs["Emission Color"].default_value=color_linear(l["color"]);p.inputs["Emission Strength"].default_value=.48
        curve.materials.append(mat)
        ob=bpy.data.objects.new("WayfindingText",curve);bpy.context.collection.objects.link(ob);ob.matrix_world=transform(l["transform"])
    sc=bpy.context.scene
    world=bpy.data.worlds.new("AtmosphereReview");world.use_nodes=True;sc.world=world
    bg=world.node_tree.nodes.get("Background")
    wcols=[(.14,.24,.33),(.43,.30,.19),(.35,.49,.57),(.17,.30,.42),(.035,.06,.12)]
    bg.inputs["Color"].default_value=color_linear(wcols[index]);bg.inputs["Strength"].default_value=.6 if index!=4 else .35
    add_light("Review_key",(-18,-36,47),(0,0,0),[2.8,3.2,3.0,2.5,3.1][index],
              [(.99,.87,.68),(1,.74,.43),(.71,.88,1),(.55,.88,.96),(.80,.91,1)][index],"SUN")
    add_light("Review_Fill",(24,-10,17),(0,10,3),2600,[.55,.80,.88],"AREA",19)
    add_light("Review_Landmark_Rim",(-18,21,19),(0,32,5),2100,[.93,.79,.54] if index<2 else [.51,.86,.98],"AREA",16)
    camdata=bpy.data.cameras.new("EyeLevel")
    cam=bpy.data.objects.new("EyeLevel",camdata);bpy.context.collection.objects.link(cam);sc.camera=cam
    camdata.lens=26.0;camdata.sensor_width=36.0;camdata.clip_end=400
    cam.location=(0,-35,3.05);look_at(cam,(0,25,5.6))
    sc.render.engine="CYCLES";sc.cycles.device="CPU";sc.cycles.samples=28;sc.cycles.use_denoising=False
    sc.render.resolution_x=960;sc.render.resolution_y=540;sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="PNG"
    sc.view_settings.view_transform="AgX";sc.view_settings.look="AgX - Medium High Contrast"
    # CPU atmospheric translation using mist pass; visually review composition.
    if index<4:
        world.mist_settings.start=12.0;world.mist_settings.depth=82.0;world.mist_settings.falloff="LINEAR"
        sc.view_layers[0].use_pass_mist=True
        sc.use_nodes=True
        n=sc.node_tree.nodes;n.clear()
        r=n.new("CompositorNodeRLayers")
        mix=n.new("CompositorNodeMixRGB");mix.blend_type="MIX"
        factor=n.new("CompositorNodeMath");factor.operation="MULTIPLY";factor.inputs[1].default_value=.38
        sc.node_tree.links.new(r.outputs["Mist"],factor.inputs[0]);sc.node_tree.links.new(factor.outputs[0],mix.inputs[0])
        sc.node_tree.links.new(r.outputs["Image"],mix.inputs[1]);mix.inputs[2].default_value=color_linear(wcols[index])
        comp=n.new("CompositorNodeComposite");sc.node_tree.links.new(mix.outputs[0],comp.inputs["Image"])
    sc.render.filepath=str(out_dir/f"sector_{index}_entry.png")
    if not detail_only:
        bpy.ops.render.render(write_still=True)
    # Secondary elevated art-review angles reveal the distinct environment
    # machinery instead of showing only the common story Lock motif. This is
    # deliberately an offline inspection camera, not a gameplay view.
    shots=[
        ((-7.0,-34.0,9.5),(-27.0,-23.0,8.1)),
        ((-8.0,-33.0,9.7),(-28.0,-22.3,7.9)),
        ((10.0,-33.0,8.3),(26.1,-21.4,5.4)),
        ((10.5,-34.0,8.1),(26.0,-24.0,5.1)),
        ((-8.0,-16.0,8.1),(-26.0,-4.4,8.0)),
    ]
    location,target=shots[index]
    cam.location=location;look_at(cam,target);camdata.lens=27.0
    # Soft explicit CPU review fill makes mechanical silhouettes legible.
    # It is not part of the Godot lighting evidence.
    add_light("GeometryInspectionFill",(location[0],location[1],location[2]+4.0),target,5000,[.78,.84,.94],"AREA",18)
    sc.render.filepath=str(out_dir/f"sector_{index}_landmark.png")
    bpy.ops.render.render(write_still=True)
    print(f"REVIEW {index} {len(data['objects'])} exact mesh instances; {len(mesh_cache)} mesh/material combinations")

for idx in indices:
    render(idx)

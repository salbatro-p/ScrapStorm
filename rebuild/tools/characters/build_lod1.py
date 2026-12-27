"""Build distance LOD1 directly from the final V2 authored geometry, never modify close-up GLBs.

Distance production: fewer primitive sides and bevel segments; remove occluded/tiny
hardware details; simplify each retained solid; merge all diffuse geometry on each
rigid pivot into one vertex-tinted material including the glow mask, using a shared emission palette texture.
All skeleton positions, clips and action sources remain the V2 originals.
"""
import os, sys, pathlib, importlib.util, inspect, math, hashlib, json, struct, zlib
from pathlib import Path
import bpy

HERE=Path(__file__).resolve().parent
BASE=HERE.parents[1]/"game/assets/characters"
OUT=Path(os.environ.get("SCRAP_LOD_OUT",BASE/"lod1"))
OUT.mkdir(parents=True,exist_ok=True)
NAMES=("patrol","erased","beast","rust","silence","zero","captain")
selected=tuple(os.environ.get("SCRAP_LOD_ACTORS",",".join(NAMES)).split(","))
assert all(n in NAMES for n in selected)
before={n:hashlib.sha256((BASE/(n+".glb")).read_bytes()).hexdigest() for n in NAMES}

# Load original author functions without executing the standard near-asset driver.
old_act=os.environ.get("SCRAP_ACTORS");old_out=os.environ.get("SCRAP_CHARACTER_OUT")
os.environ["SCRAP_ACTORS"]="__LOD_SOURCE_ONLY__"
os.environ["SCRAP_CHARACTER_OUT"]=str(OUT)
spec=importlib.util.spec_from_file_location("scrap_v2_author",HERE/"build_characters.py")
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
if old_act is None:os.environ.pop("SCRAP_ACTORS",None)
else:os.environ["SCRAP_ACTORS"]=old_act
if old_out is None:os.environ.pop("SCRAP_CHARACTER_OUT",None)
else:os.environ["SCRAP_CHARACTER_OUT"]=old_out

# One material per pivot, including emissive optics. UVs map within an interior colour tile
# of a small authored emission palette (black tile for non-emissive surfaces).
# The standard glTF KHR_materials_emissive_strength extension retains intensity.
# This avoids a separate emissive material/draw submission on every rigid joint.
GLOW_NAMES=sorted([m.name for m in A.M.values() if m.node_tree.nodes.get("Principled BSDF").inputs["Emission Strength"].default_value>0])
ATLAS_COLS=len(GLOW_NAMES)+1
ATLAS_TILE=16
ATLAS_W=ATLAS_COLS*ATLAS_TILE
ATLAS_H=16
GLOW_SLOT={n:i+1 for i,n in enumerate(GLOW_NAMES)}
GLOW_STRENGTH=max(float(A.M[n].node_tree.nodes.get("Principled BSDF").inputs["Emission Strength"].default_value) for n in GLOW_NAMES)
def linear_to_srgb(v):
    v=max(0.,min(1.,v))
    return round(255*(12.92*v if v<=.0031308 else 1.055*v**(1/2.4)-.055))
def emission_png():
    values=[(0,0,0)]
    for n in GLOW_NAMES:
        mat=A.M[n];bs=mat.node_tree.nodes.get("Principled BSDF");e=bs.inputs["Emission Color"].default_value
        strength=bs.inputs["Emission Strength"].default_value
        values.append(tuple(linear_to_srgb(float(x)*strength/GLOW_STRENGTH) for x in e[:3]))
    scan=bytes([c for v in values for _ in range(ATLAS_TILE) for c in v])
    raw=(b"\x00"+scan)*ATLAS_H
    def chunk(tag,d):
        return struct.pack(">I",len(d))+tag+d+struct.pack(">I",zlib.crc32(tag+d)&0xffffffff)
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",ATLAS_W,ATLAS_H,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")
PNG=emission_png()
def attach_glow_atlas(file):
    b=file.read_bytes();jl=struct.unpack_from("<I",b,12)[0];doc=json.loads(b[20:20+jl]);bl=struct.unpack_from("<I",b,20+jl)[0];binary=b[28+jl:28+jl+bl]
    assert len(doc["materials"])==1,file
    # No pre-existing images in the distance PBR material.
    assert not doc.get("images"),file
    offset=len(binary)
    image_view=len(doc["bufferViews"]);doc["bufferViews"].append({"buffer":0,"byteOffset":offset,"byteLength":len(PNG)})
    binary+=PNG;binary+=b"\0"*((-len(binary))%4)
    doc["buffers"][0]["byteLength"]=offset+len(PNG)
    doc["images"]=[{"name":"Original distance emission palette","bufferView":image_view,"mimeType":"image/png"}]
    doc["samplers"]=[{"magFilter":9728,"minFilter":9728,"wrapS":33071,"wrapT":33071}]
    doc["textures"]=[{"sampler":0,"source":0}]
    m=doc["materials"][0];m["emissiveTexture"]={"index":0,"texCoord":0};m["emissiveFactor"]=[1.,1.,1.]
    m.setdefault("extensions",{})["KHR_materials_emissive_strength"]={"emissiveStrength":GLOW_STRENGTH}
    if "KHR_materials_emissive_strength" not in doc.setdefault("extensionsUsed",[]):doc["extensionsUsed"].append("KHR_materials_emissive_strength")
    m["name"]="LOD1 shared vertex tint and emissive palette"
    j=json.dumps(doc,ensure_ascii=False,separators=(",",":")).encode("utf-8");j+=b" "*((-len(j))%4)
    out=struct.pack("<4sII",b"glTF",2,28+len(j)+len(binary))+struct.pack("<I4s",len(j),b"JSON")+j+struct.pack("<I4s",len(binary),b"BIN\0")+binary
    file.write_bytes(out)

# Make a reduced tessellation pass at the original authored contour primitives.
# The joint coordinates and all custom polygon outlines are otherwise unchanged.
def primitive_cap(name,limits):
    old=getattr(A,name); sig=inspect.signature(old)
    def wrapped(*args,**kwargs):
        b=sig.bind(*args,**kwargs);b.apply_defaults()
        for k,v in limits.items(): b.arguments[k]=min(v,b.arguments[k])
        return old(*b.args,**b.kwargs)
    setattr(A,name,wrapped)

primitive_cap("bevel",{"seg":1})
primitive_cap("ell",{"seg":12,"rings":6})
primitive_cap("cylinder",{"v":10})
primitive_cap("tube",{"v":7})
primitive_cap("torus",{"seg":14,"small":5})
primitive_cap("shell",{"v":12})

# Keep medium hardware shapes that contribute to silhouette or read of an actor,
# sacrifice only joint-fastening details below a credible distance pixel.
OMIT=(
    "retainer","brass rivet","engraving","abrasion","optic fastener","small red",
    "diagnostic engraving","temple air slit","tibial vents","forearm seam",
    "surface seam","finned heat spreader","numbered ledger notch","brow serial stud",
    "segment boot tread","segmented boot tread","reactor retainer","retention pin",
    "heat slot","streaked band","pressure tube ring","boot tread"
)
# Eye/emission and intentional silhouette geometry (horn, vent slat, rib, tail etc.)
# remain even if geometry is physically small.
def removable(o):
    n=o.name.lower(); mat=o.data.materials[0] if o.data.materials else None
    if mat and mat.use_nodes:
        nd=mat.node_tree.nodes.get("Principled BSDF")
        if nd and nd.inputs["Emission Strength"].default_value>0:return False
    if any(k in n for k in OMIT):
        # No accidental omission of large pieces. Use world-space dimensions.
        d=sorted(float(x) for x in o.dimensions)
        if max(d)<.18:return True
        # Fin blades/tread plates are broad but very thin; these are not silhouette anchors.
        if d[0]<.025 and d[2]<.23:return True
    return False

def consolidate_lod1():
    cur=A.CUR
    # One material for non-luminous surfaces, retaining COLOR_0 actor color.
    if "LOD1 original tint" not in A.M:
        A.paint("LOD1 original tint","FFFFFF",.31,.59,grain=False)
    merged=A.M["LOD1 original tint"]
    bpy.context.view_layer.update()
    src=[o for o in list(cur.objects) if o.type=="MESH"]
    remove=[o for o in src if removable(o)]
    for o in remove:bpy.data.objects.remove(o,do_unlink=True)
    src=[o for o in list(cur.objects) if o.type=="MESH"]
    by_parent={}; total_before=0; total_after=0; DG=bpy.context.evaluated_depsgraph_get()
    for o in src:
        old=o.data; mat=old.materials[0]; nd=mat.node_tree.nodes.get("Principled BSDF")
        em=nd.inputs["Emission Strength"].default_value
        base=tuple(mat.diffuse_color)
        new=bpy.data.meshes.new_from_object(o.evaluated_get(DG),preserve_all_data_layers=True,depsgraph=DG)
        o.modifiers.clear();o.data=new
        new.calc_loop_triangles(); oldtris=len(new.loop_triangles);total_before+=oldtris
        # Decimation only on moderately dense solids. Emissive apertures and tiny
        # silhouette elements keep reduced authored topology rather than collapse.
        if oldtris>55 and em<=0:
            is_main=any(word in o.name.lower() for word in ("torso","chest","skull","head","jaw","helmet","mask","chassis","leg","arm","shell","skirt","cloak","coat","guard","crown","fins","vane"))
            d=sorted(float(v) for v in o.dimensions)
            if d[-1]>.06:
                mod=o.modifiers.new("Distance topology collapse","DECIMATE");mod.decimate_type="COLLAPSE"
                mod.ratio=.64 if is_main else .50
                mod.use_collapse_triangulate=True
                bpy.context.view_layer.update();DG=bpy.context.evaluated_depsgraph_get()
                reduced=bpy.data.meshes.new_from_object(o.evaluated_get(DG),preserve_all_data_layers=True,depsgraph=DG)
                reduced.calc_loop_triangles()
                if len(reduced.loop_triangles)>=max(4,oldtris*.24):
                    o.modifiers.clear();o.data=reduced;new=reduced
                else:o.modifiers.clear()
        new.calc_loop_triangles();total_after+=len(new.loop_triangles)
        preserve=em>0
        target=merged
        new.materials.clear();new.materials.append(target)
        # Material-specific UV island lies entirely inside a uniform palette tile,
        # preserving original gradients while preventing cross-tile interpolation. No diffuse texture reads.
        uv=new.uv_layers.active or new.uv_layers.new(name="UVMap")
        u=(GLOW_SLOT.get(mat.name,0)+.5)/ATLAS_COLS
        for poly in new.polygons:
            poly.material_index=0
            for li in poly.loop_indices:
                # Retain non-degenerate authored UV gradients inside the selected
                # colour tile, so tangent/UV generation remains well-defined.
                olduv=uv.data[li].uv.copy()
                uv.data[li].uv=(u+(.4/ATLAS_COLS)*(2*math.atan(olduv.x)/math.pi),.5+.4*(2*math.atan(olduv.y)/math.pi))
        ca=new.color_attributes.new(name="Tint",type="BYTE_COLOR",domain="CORNER")
        new.color_attributes.active_color=ca
        for poly in new.polygons:
            for li in poly.loop_indices:
                v=new.vertices[new.loops[li].vertex_index].co
                # Same V2 linear vertex tint. Preserve subtle local color variance,
                # omit only sub-pixel texture grain at distance.
                n=.96+.032*math.sin(v.x*22.4+v.z*17.2)+.022*math.cos(v.y*31.7-v.z*8.4)
                ca.data[li].color=tuple(max(0,min(1,b*(1.0 if preserve else n))) for b in base[:3])+(1.,)
        by_parent.setdefault(o.parent,[]).append(o)
    for parent,group in by_parent.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in group:o.select_set(True)
        focus=group[0];bpy.context.view_layer.objects.active=focus
        if len(group)>1:bpy.ops.object.join()
        bpy.context.object.name=(parent.name if parent else "Static")+" · distance shell"
        ca=bpy.context.object.data.color_attributes.get("Tint")
        if ca:bpy.context.object.data.color_attributes.active_color=ca
    print("DISTANCE_GEOM",len(remove),"tiny parts omitted; reduced originals",total_before,"to",total_after,"triangles;",len(by_parent),"rigid submissions before materials",flush=True)

A.consolidate=consolidate_lod1
for name,actor in A.SPECS:
    if name not in selected:continue
    A.start(name)
    if name=="patrol":A.drone("Patrol • Hull sentry",1.52,True);typ="patrol"
    elif name=="beast":A.beast();typ="beast"
    else:A.robot_body(actor);typ=actor.get("style","robot")
    A.export_current(name,typ)
    attach_glow_atlas(OUT/(name+".glb"))

for n,d in before.items():
    assert hashlib.sha256((BASE/(n+".glb")).read_bytes()).hexdigest()==d, f"Close-up asset modified: {n}"
print("LOD1_NEAR_ASSET_HASHES_UNCHANGED",len(before),flush=True)

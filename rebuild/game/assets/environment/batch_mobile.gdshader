// Original palette-driven mobile instancing; preserve every transform and silhouette.
shader_type spatial;
render_mode cull_back, vertex_lighting, diffuse_lambert, specular_disabled;
uniform float glow=0.0;
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.85;
 METALLIC=0.0;
 EMISSION=COLOR.rgb*glow;
}

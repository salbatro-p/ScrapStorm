// Original opaque vertex-palette wall trim: alpha is emission data, not transparency.
shader_type spatial;
render_mode cull_back, vertex_lighting, diffuse_lambert, specular_disabled;
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.85;
 METALLIC=0.0;
 EMISSION=COLOR.rgb*(COLOR.a*.4);
}

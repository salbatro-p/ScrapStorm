shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D surface_map: source_color,filter_linear_mipmap,repeat_enable;
uniform float scale_m=2.5;
uniform float metal=.24;
varying vec3 world_position;
varying vec3 world_normal;
void vertex(){
 world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 n=abs(world_normal);
 vec2 uv=n.y>=max(n.x,n.z)?world_position.xz:(n.x>=n.z?world_position.zy:world_position.xy);
 ALBEDO=texture(surface_map,uv/scale_m).rgb;
 ROUGHNESS=.68;
 METALLIC=metal;
}

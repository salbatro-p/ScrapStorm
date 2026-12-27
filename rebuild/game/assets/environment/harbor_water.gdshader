shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform vec4 deep_color:source_color=vec4(.045,.18,.22,1);
uniform vec4 crest_color:source_color=vec4(.23,.54,.56,1);
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;
}
void fragment(){
 float t=TIME;
 float ridge=sin(world.x*.8+world.z*.27+t*.82)+.46*sin(world.z*1.33-world.x*.31-t*.58);
 float ripple=.5+.5*sin(world.x*2.1+world.z*1.21+ridge*.84+t*.71);
 float glint=smoothstep(.76,1.0,ripple)*(.32+.21*sin(world.z*.21+t*.23));
 ALBEDO=mix(deep_color.rgb,crest_color.rgb,glint);
 ROUGHNESS=.52;METALLIC=.08;
 EMISSION=crest_color.rgb*glint*.07;
}

// Original holographic material for Saqr's recorded counterpart.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float motion_gain : hint_range(0.0,1.0) = 1.0;
uniform vec4 tint : source_color = vec4(.22,.91,.81,1.0);
varying float world_height;
void vertex(){world_height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;}
void fragment(){
 float edge=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),1.8);
 float scan=.5+.5*sin(world_height*23.0-TIME*7.0*motion_gain);
 float band=smoothstep(.62,.90,scan);
 ALBEDO=mix(tint.rgb,vec3(.84,1.0,.96),clamp(edge+band*.11,0.0,1.0));
 EMISSION=ALBEDO*.36;
 ALPHA=clamp(.33+edge*.28+band*.08*motion_gain,.0,.7);
}

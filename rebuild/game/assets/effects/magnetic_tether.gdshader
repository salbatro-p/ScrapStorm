shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.27,1.0,0.86,1.0);
void fragment() {
 float braid=0.5+0.5*cos((UV.x*3.0+UV.y*5.0-TIME*1.8)*6.2831853);
 float filament=smoothstep(0.62,0.93,braid);
 float pulse=pow(0.5+0.5*cos((UV.y*4.0+TIME*2.2)*6.2831853),5.0);
 ALBEDO=mix(tint.rgb,vec3(0.80,1.0,0.94),pulse);
 ALPHA=(0.15+filament*0.58+pulse*0.19)*smoothstep(0.0,0.07,UV.y)*(1.0-smoothstep(.92,1.0,UV.y));
}

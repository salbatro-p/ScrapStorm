shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color=vec4(0.23,0.64,1.0,1.0);
uniform float charge : hint_range(0.0,1.0)=1.0;
uniform float hit_flash : hint_range(0.0,1.0)=0.0;
vec2 hex_local(vec2 p) {
 const vec2 ratio=vec2(1.0,1.7320508);
 vec2 a=mod(p,ratio)-ratio*0.5;
 vec2 b=mod(p-ratio*0.5,ratio)-ratio*0.5;
 return dot(a,a)<dot(b,b)?a:b;
}
void fragment() {
 vec2 h=abs(hex_local(UV*vec2(18.0,10.4)));
 float edge=max(h.x,dot(h,vec2(0.5,0.8660254)));
 float grid=smoothstep(.448,.493,edge);
 float fresnel=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),2.8);
 float sweep=pow(0.5+0.5*cos((UV.y-TIME*.31)*19.0),10.0);
 float opacity=(grid*.16+fresnel*.25+sweep*.055)*(.30+charge*.70);
 opacity+=hit_flash*(grid*.28+fresnel*.21);
 // From the first-person camera inside the sphere, keep the sights readable.
 if(!FRONT_FACING) opacity*=0.15;
 ALBEDO=mix(tint.rgb,vec3(.88,.98,1.0),clamp(hit_flash+fresnel*.28,0.0,1.0));
 ALPHA=clamp(opacity,0.0,.65);
}

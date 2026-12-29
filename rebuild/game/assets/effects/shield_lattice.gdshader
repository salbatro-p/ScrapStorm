shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color=vec4(.23,.64,.86,1.0);
uniform float charge : hint_range(0.0,1.0)=1.0;
uniform float hit_flash : hint_range(0.0,1.0)=0.0;
void fragment(){
 vec2 p=UV;
 float border=1.0-smoothstep(.015,.045,min(min(p.x,1.0-p.x),min(p.y,1.0-p.y)));
 float stripes=pow(.5+.5*cos((p.y+p.x*.11)*80.0),26.0)*.045;
 float sweep=pow(.5+.5*cos((p.y-TIME*.31)*19.0),18.0);
 float rails=1.0-smoothstep(.005,.022,abs(p.x-.12));
 rails+=1.0-smoothstep(.005,.022,abs(p.x-.88));
 float opacity=(border*.28+rails*.09+stripes+sweep*.055)*(.30+charge*.70);
 opacity+=hit_flash*(border*.35+rails*.10);
 // Thin panel edges carry the status. Inside the deflector the viewing
 // direction is never filled by an opaque magical sphere.
 if(!FRONT_FACING) opacity*=.30;
 ALBEDO=mix(tint.rgb,vec3(.88,.98,1.0),hit_flash*.62+border*.12);
 ALPHA=clamp(opacity,0.0,.50);
}

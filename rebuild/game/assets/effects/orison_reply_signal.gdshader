// Original cinematic signal. One translucent surface, no realtime lights.
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled;
uniform float progress : hint_range(0,1)=0.0;
uniform bool quiet=false;
uniform bool reduced_motion=false;
varying vec4 signal_tint;
void vertex(){signal_tint=COLOR;}
void fragment(){
 float phase=clamp(progress,0.0,1.0);
 float reveal=smoothstep(UV.x-0.085,UV.x+0.035,phase);
 float carrier=UV.y;
 float wave=1.0;
 if(!reduced_motion){wave=.88+.12*sin(phase*18.0-UV.x*5.0);}
 float dim=quiet && carrier>.55 ? .10 : 1.0;
 if(carrier<.08 && !quiet)dim=0.0;
 if(carrier>.18 && carrier<.22 && quiet)dim=0.0;
 vec3 palette=quiet ? vec3(.68,.68,1.0) : vec3(.35,1.0,.79);
 vec3 tint=mix(signal_tint.rgb,palette,quiet?.65:.30);
 ALBEDO=tint*(quiet?.92:1.10);
 ALPHA=clamp(reveal*dim*wave*signal_tint.a,0.0,1.0);
}

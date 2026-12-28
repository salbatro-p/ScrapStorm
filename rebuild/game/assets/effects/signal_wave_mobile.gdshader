shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.75,0.32,1.0);
uniform float phase : hint_range(0.0,1.0) = 0.0;
// Conservative analytic geometric support, never modifies the original world-mask UV.
uniform float support_scale : hint_range(0.1,1.0) = 1.0;
// 0 pulse, 1 magnet, 2 shield, 3 time, 4 meteor
uniform int form = 0;
float band(float d,float center,float width) {
 return 1.0 - smoothstep(width * 0.35, width, abs(d-center));
}
void fragment() {
 vec2 p=(UV*2.0-1.0)*support_scale;
 float d=length(p);
 float a=atan(p.y,p.x);
 float t=clamp(phase,0.0,1.0);
 float front=0.13+0.81*(1.0-pow(1.0-t,2.3));
 // The silhouette and motion communicate a different function, not merely
 // different colors. Magnetic field contracts; shield has a six-sided cage;
 // slow-time holds a stationary clock band with rotating indices.
 if(form==1) front=0.95-0.71*t;
 if(form==2) {
  front=0.45+0.40*smoothstep(0.0,0.32,t);
  float face=mod(a+0.5235988,1.04719755)-0.5235988;
  d*=cos(face)/0.8660254;
 }
 if(form==3) front=0.82;
 float core=band(d,front,0.033);
 float glow=band(d,front,0.092)*0.40;
 float details=0.0;
 if (form==0) {
  details=band(d,front-0.10,0.03)*0.64 + band(d,front-0.18,0.045)*0.24;
  details+=band(d,front-0.04,0.065)*smoothstep(0.4,0.93,cos(a*24.0))*0.28;
 } else if (form==1) {
  float spiral=0.5+0.5*cos(a*3.0-d*17.0-t*13.0);
  float corridor=smoothstep(front*.18,front*.34,d)*(1.0-smoothstep(front*.91,front,d));
  details=corridor*smoothstep(.72,.96,spiral)*.8;
  details+=band(d,front*0.43,0.045)*smoothstep(0.3,0.86,cos(a*6.0+t*13.0))*0.55;
 } else if (form==2) {
  float plates=smoothstep(-0.25,0.25,cos(a*6.0));
  details=band(d,front*0.81,0.045)*plates*0.9 + band(d,front*0.54,0.05)*0.45;
 } else if (form==3) {
  float ticks=smoothstep(0.78,0.98,cos(a*24.0+t*3.5));
  float clock_hand=smoothstep(.985,.998,cos(a-t*6.2831853));
  float second=smoothstep(.986,.998,cos(a+t*2.1+1.2));
  float ray=smoothstep(.08,.11,d)*(1.0-smoothstep(front*.78,front*.82,d));
  details=band(d,front*0.82,0.075)*ticks + band(d,front*0.50,0.03)*0.62+ray*(clock_hand+second*.68)*.85;
 } else {
  float jagged=0.025*sin(a*13.0)+0.018*cos(a*21.0);
  core=band(d,front+jagged,0.048);
  details=band(d,front*0.66+jagged,0.05)*0.8
    + smoothstep(0.8,0.96,cos(a*15.0))*smoothstep(front*0.45,front*0.80,d)*(1.0-smoothstep(front*0.81,front,d))*0.55;
 }
 vec3 hot=mix(tint.rgb,vec3(1.0,0.97,0.84),clamp(core*0.76,0.0,1.0));
 ALBEDO=hot;
 ALPHA=clamp(core+glow+details,0.0,1.0)*pow(1.0-t,0.72)*(1.0-smoothstep(0.96,1.0,d));
}

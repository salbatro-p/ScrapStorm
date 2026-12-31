// Original metrical deck architecture: pressure-sealed ceramic cargo plates,
// dark EVA walkway, recessed service grilles, amber maintenance boundaries.
// Macro zones are distinct from plate detail; derivative-filtered fine edges.
uniform vec4 base_color : source_color=vec4(.21,.28,.34,1.);
uniform vec4 accent_color : source_color=vec4(.45,.55,.59,1.);
uniform vec4 seam_color : source_color=vec4(.045,.065,.08,1.);
uniform int sector_style=4;
uniform float tile_scale=3.1;
uniform float roughness_value=.6;
uniform float metalness=.32;
uniform vec4 ceramic : source_color=vec4(.34,.39,.42,1.);
uniform vec4 walkway : source_color=vec4(.085,.12,.16,1.);
uniform vec4 safety_amber : source_color=vec4(.72,.36,.10,1.);
uniform vec4 titanium : source_color=vec4(.22,.28,.31,1.);
varying vec3 deck_position;
float d_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float d_line(float x,float w){float aa=max(fwidth(x),.0003);return 1.-smoothstep(w-aa,w+aa,abs(x));}
float d_box(vec2 p,vec2 b){return max(abs(p.x)-b.x,abs(p.y)-b.y);}
float d_fill(float d){return 1.-smoothstep(-max(fwidth(d),.0005),max(fwidth(d),.0005),d);}
void vertex(){deck_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=deck_position.xz;
 float ax=abs(p.x);
 float corridor=1.-smoothstep(5.65,5.78,ax);
 float grille=smoothstep(8.65,8.72,ax)*(1.-smoothstep(10.03,10.10,ax));
 float side_strip=smoothstep(5.78,5.88,ax)*(1.-smoothstep(8.55,8.65,ax));
 vec2 q=vec2(p.x/3.2,p.y/4.8);
 q.x+=floor(q.y)*.5;
 vec2 f=fract(q)-.5;
 float edge=max(abs(f.x),abs(f.y));
 float joint=d_line(edge-.5,.012), rim=d_line(edge-.477,.006);
 float chamfer=d_fill(max(abs(f.x)+abs(f.y)-.899,edge-.468));
 float salt=d_hash(floor(q));
 vec3 col=ceramic.rgb*(.83+.18*salt);
 col=mix(col,titanium.rgb,.16*chamfer);
 col=mix(col,seam_color.rgb,joint*.91);
 col+=rim*.018;
 // Narrow mechanical access locks with four recessed fasteners per plate.
 vec2 a=abs(f)-vec2(.39,.39);
 float fastener=d_fill(length(a*vec2(1.0,1.5))-.021);
 float screw=d_line(a.x,.004)*fastener;
 col=mix(col,titanium.rgb,fastener);col*=1.-.24*screw;
 float long_grip=d_line(fract(p.y/.46)-.5,.024);
 float pad=d_fill(d_box(vec2(mod(p.x+1.8,3.6)-1.8,mod(p.y+1.2,2.4)-1.2),vec2(1.65,1.08)));
 float fine=d_line(fract((p.x+p.y*.38)*3.2)-.5,.034);
 vec3 path=walkway.rgb*(.91+.14*pad-.10*long_grip-.08*fine);
 col=mix(col,path,corridor);
 float bumper=d_line(ax-6.12,.065)+d_line(ax-8.28,.045);
 float hatch=d_fill(d_box(vec2(ax-7.18,mod(p.y+2.9,5.8)-2.9),vec2(.71,2.58)));
 vec3 service=mix(titanium.rgb,walkway.rgb,hatch*.78);
 service=mix(service,safety_amber.rgb,clamp(bumper,0.,1.));
 col=mix(col,service,side_strip);
 float bar=d_line(fract(p.y/.24)-.5,.13);
 vec3 grid=mix(seam_color.rgb,titanium.rgb,bar*.78);
 col=mix(col,grid,grille);
 float stripe=d_line(ax-10.25,.105)*step(.35,fract(p.y*.46+ax*.9));
 col=mix(col,safety_amber.rgb,stripe*.85);
 ALBEDO=col;
 ROUGHNESS=mix(.53,.83,corridor);
 METALLIC=mix(.62,.08,corridor);
#ifdef ORBITAL_QUALITY
 float h=(1.-joint)*.016+rim*.006+pad*corridor*.008+bar*grille*.012-fastener*.002;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 r1=cross(dy,NORMAL),r2=cross(NORMAL,dx);
 float det=dot(dx,r1);
 NORMAL=normalize(max(abs(det),.00001)*NORMAL-sign(det)*(dFdx(h)*r1+dFdy(h)*r2));
#else
 METALLIC=0.;
#endif
}

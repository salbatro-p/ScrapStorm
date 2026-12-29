// Lower-cost original world-space material. Exact sector motif and palette retained;
// no per-fragment multi-octave noise or dynamic specular.
shader_type spatial;
render_mode cull_back, vertex_lighting, diffuse_lambert, specular_disabled;
uniform vec4 base_color : source_color = vec4(.16,.19,.23,1);
uniform vec4 accent_color : source_color = vec4(.29,.34,.38,1);
uniform vec4 seam_color : source_color = vec4(.06,.08,.10,1);
uniform int sector_style : hint_range(0,4)=0;
uniform float tile_scale=2.5;
uniform float roughness_value=0.75;
uniform float metalness=0.15;
varying vec3 world_position;
float hash21(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float smooth_field(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
void vertex(){world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_position.xz;vec2 tile=p/tile_scale;
 vec2 q=sector_style==4?vec2(tile.x+floor(tile.y)*.5,tile.y):tile;
 vec2 f=fract(q);float salt=hash21(floor(q));
 float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
 float seam=1.0-smoothstep(.009,.04,edge);
 vec3 c=mix(base_color.rgb,accent_color.rgb,.20+salt*.29);
 if(sector_style==0){c=mix(c,seam_color.rgb,seam*.72);c*=mix(1.01,.72,1.0-smoothstep(6.7,7.02,abs(p.x)));}
 else if(sector_style==1){
  float strata=smooth_field(p*.18);float deposit=smooth_field(p*.78);
  float ripple=sin(7.5*p.y+2.5*sin(.38*p.x)+strata*3.2);
  c=mix(base_color.rgb,accent_color.rgb,.13+strata*.46+deposit*.25);
  c*=.93+ripple*.055;
  c=mix(c,seam_color.rgb,.18*smoothstep(.68,.98,deposit));
 }
 else if(sector_style==2){
  float drift=smooth_field(p*.16);
  float ice=min(abs(fract(tile.x+tile.y*.59+drift*.13)-.5),abs(fract(tile.x*.84-tile.y*1.07+drift*.21)-.5));
  c=mix(base_color.rgb,accent_color.rgb,.2+drift*.55);
  c=mix(c,seam_color.rgb,(1.0-smoothstep(.008,.03,ice))*.65);
  c+=accent_color.rgb*(smoothstep(.027,.04,ice)-smoothstep(.045,.065,ice))*.11;
 }
 else if(sector_style==3){
  float crossrib=1.-smoothstep(.07,.16,abs(fract(p.y*1.4)-.5));
  float slip=1.-smoothstep(.025,.09,abs(fract((p.x+abs(fract(p.y*.7)-.5)*.4)*3.1)-.5));
  float panelJoint=1.-smoothstep(.016,.038,abs(fract(p.x/3.1)-.5));
  c=mix(base_color.rgb,accent_color.rgb,.22+.22*hash21(vec2(floor(p.x/3.1),0)));
  c*=1.-.23*crossrib-.12*slip;
  c=mix(c,seam_color.rgb,panelJoint*.63);
 }
 else {c=mix(c,seam_color.rgb,seam*.82);c*=.9+salt*.20;}
 ALBEDO=c;ROUGHNESS=roughness_value;METALLIC=0.0;
}

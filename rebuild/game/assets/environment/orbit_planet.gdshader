// Distant original fictional planet, seamless 3D local-direction noise.
// This avoids the visible pole-to-pole discontinuity of equirectangular noise.
shader_type spatial;
render_mode unshaded, cull_back;
varying vec3 spherical_position;
float hash31(vec3 p) {
    p=fract(p*.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float noise31(vec3 p) {
    vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.0-2.0*f);
    float a=mix(hash31(i),hash31(i+vec3(1,0,0)),f.x);
    float b=mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x);
    float c=mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x);
    float d=mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1,1,1)),f.x);
    return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
void vertex() {
    spherical_position=normalize(VERTEX);
}
void fragment() {
    vec3 dir=normalize(spherical_position);
    vec3 p=dir*vec3(9.6,7.1,9.6);
    float continent=noise31(p*.56)*.64+noise31(p*1.5)*.22+noise31(p*4.1)*.14;
    float cloud=noise31(p*.76+vec3(dir.y*.62,0.0,-dir.x*.35))*.65+noise31(p*2.4)*.35;
    vec3 ocean=vec3(.06,.18,.30);
    vec3 land=vec3(.20,.33,.25);
    vec3 color=mix(ocean,land,smoothstep(.51,.62,continent));
    color=mix(color,vec3(.72,.83,.88),smoothstep(.56,.85,cloud)*.71);
    float light=max(.17,dot(normalize(NORMAL),normalize(vec3(-.65,.35,.72)))*.85+.14);
    float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.7);
    ALBEDO=color*light+vec3(.065,.24,.41)*rim*.86;
}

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
// Original gas giant: turbulent zonal clouds, cold upper haze, fixed solar
// direction and soft night-side terminator. No Earth photograph or borrowed art.
void fragment() {
    vec3 d=normalize(spherical_position);
    float latitude=asin(clamp(d.y,-1.0,1.0));
    float curl=noise31(d*5.8+vec3(3.1,1.7,0.0));
    float fine=noise31(d*22.0+vec3(0.0,curl*4.0,0.0));
    float broad=noise31(d*vec3(5.0,19.0,5.0));
    float lat=latitude+.11*(curl-.5)+.035*(fine-.5);
    float belts=.5+.5*sin(lat*29.0 + .75*sin(lat*9.0)+.45*broad);
    float thread=.5+.5*sin(lat*75.0+fine*1.4);
    vec3 deep=vec3(.29,.20,.16);
    vec3 sand=vec3(.57,.41,.29);
    vec3 ice=vec3(.65,.72,.75);
    vec3 cloud=mix(deep,sand,smoothstep(.15,.85,belts));
    cloud=mix(cloud,ice,smoothstep(.44,.84,broad)*.58);
    cloud*=.84+.19*fine+.045*thread;
    float polar=smoothstep(.78,1.37,abs(latitude));
    cloud=mix(cloud,vec3(.19,.32,.40),polar*.75);
    float solar=dot(d,normalize(vec3(-.71,.37,.59)));
    float daylight=smoothstep(-.13,.30,solar)*(max(solar,0.)*.82+.18);
    float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.4);
    vec3 scatter=vec3(.075,.19,.30)*rim*(.20+.8*smoothstep(-.25,.40,solar));
    ALBEDO=cloud*(.014+daylight)+scatter;
}

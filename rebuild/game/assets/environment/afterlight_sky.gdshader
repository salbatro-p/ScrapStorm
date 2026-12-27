shader_type sky;

float hash21(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
vec4 moon(vec3 ray, vec3 dir, float radius, vec3 tone, vec3 sun) {
    dir=normalize(dir);
    vec3 right=normalize(cross(vec3(0,1,0),dir));
    vec3 up=cross(dir,right);
    vec2 uv=vec2(dot(ray,right),dot(ray,up))/radius;
    float r2=dot(uv,uv);
    float edge=1.0-smoothstep(.97,1.0,r2);
    if(r2>1.02 || dot(ray,dir)<0.0) return vec4(0.0);
    vec3 n=normalize(vec3(uv,sqrt(max(0.0,1.0-r2))));
    float lambert=max(0.0,dot(n,normalize(sun)));
    float band=.88+.07*sin(uv.x*26.0+sin(uv.y*17.0)*1.6)+.045*cos(uv.y*43.0+uv.x*13.0);
    float crater=1.0-.24*(1.0-smoothstep(.13,.25,length(uv-vec2(-.23,.17))))-.16*(1.0-smoothstep(.08,.17,length(uv-vec2(.34,-.22))));
    vec3 surface=tone*(.09+.91*lambert)*band*crater;
    surface+=tone*.065*pow(r2,5.0);
    return vec4(surface,edge);
}
void sky() {
    vec3 ray=normalize(EYEDIR);
    float up=clamp(ray.y,0.0,1.0);
    vec3 col=mix(vec3(.198,.123,.225),vec3(.012,.025,.066),pow(up,.38));
    vec3 horizon_dir=vec3(ray.x,0,ray.z);horizon_dir/=max(length(horizon_dir),.0001);
    float dawn=pow(max(0.0,dot(horizon_dir,normalize(vec3(-.8,0,-.6)))),5.0);
    col+=vec3(.46,.21,.10)*dawn*exp(-abs(ray.y)*5.8);
    float fold=ray.y-.13-.045*sin(atan(ray.z,ray.x)*2.2);
    float veil=exp(-fold*fold*98.0);
    col+=vec3(.065,.036,.084)*veil*(.8+.2*sin(ray.x*7.0));
    vec2 cell=SKY_COORDS*vec2(1024.0,512.0);
    float r=hash21(floor(cell));
    float star=(1.0-smoothstep(.045,.17,length(fract(cell)-.5)))*smoothstep(.994,.999,r)*smoothstep(.07,.35,up);
    col+=vec3(.66,.79,1.0)*star*.72;
    vec4 a=moon(ray,vec3(-.37,.32,-.87),.078,vec3(.60,.75,.87),vec3(-.72,.45,.42));
    vec4 b=moon(ray,vec3(.58,.51,-.63),.029,vec3(.91,.58,.37),vec3(-.7,.55,.30));
    col=mix(col,a.rgb,a.a);
    col=mix(col,b.rgb,b.a);
    if (ray.y<0.0) col=mix(col,vec3(.09,.06,.10),smoothstep(0.0,.32,-ray.y));
    COLOR=col;
}

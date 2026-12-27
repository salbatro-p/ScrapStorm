shader_type sky;
void sky(){
 vec3 ray=normalize(EYEDIR);
 float up=clamp(ray.y,0.0,1.0);
 vec3 teal=mix(vec3(.18,.34,.37),vec3(.015,.070,.11),pow(up,.45));
 vec3 horizontal=vec3(ray.x,0,ray.z);horizontal/=max(.0001,length(horizontal));
 float orange=pow(max(0.0,dot(horizontal,normalize(vec3(.57,0,-.82)))),8.0)*exp(-abs(ray.y)*6.0);
 teal+=vec3(.45,.19,.055)*orange;
 float sheet=.5+.5*sin(ray.x*12.0+ray.y*25.0+sin(ray.z*7.0)*1.5);
 teal+=vec3(.035,.057,.058)*sheet*exp(-abs(ray.y-.15)*8.0);
 COLOR=teal;
}

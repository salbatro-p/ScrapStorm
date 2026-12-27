// Original procedural star canopy. Only used in Edge of the Ship.
shader_type sky;
uniform vec3 horizon : source_color = vec3(0.016,0.025,0.039);
uniform vec3 zenith : source_color = vec3(0.003,0.006,0.015);
uniform float focal_star_strength : hint_range(0.0,2.0) = 0.0;

float hash21(vec2 uv) {
    vec3 p = fract(vec3(uv.xyx)*.1031);
    p += dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
void sky() {
    vec2 uv = SKY_COORDS;
    float h = pow(clamp(abs(EYEDIR.y),0.0,1.0),.55);
    vec3 c = mix(horizon,zenith,h);
    vec2 field = uv*vec2(1500.0,750.0);
    float star = hash21(floor(field));
    float distance_to_star = length(fract(field)-vec2(.5));
    float radius = mix(.056,.19,pow(star,6.0));
    float points = (1.0-smoothstep(radius*.42,radius,distance_to_star))*smoothstep(.993,.999,star);
    vec3 tint = mix(vec3(.45,.72,1.0),vec3(1.0,.75,.52),hash21(floor(field)+12.0));
    c += tint*points*.80;
    // Nora's first visible star is an original celestial point, deliberately
    // placed along the newly-opened ceiling slit. Edge sky keeps strength zero.
    vec3 star_dir=normalize(vec3(0.0,.69,-.72));
    float d=sqrt(max(0.0,2.0*(1.0-dot(normalize(EYEDIR),star_dir))));
    float core=1.0-smoothstep(.002,.0055,d);
    float halo=exp(-d*160.0)*.38*(1.0-smoothstep(.016,.029,d));
    c+=vec3(1.0,.94,.79)*(core+halo)*focal_star_strength;
    COLOR = c;
}

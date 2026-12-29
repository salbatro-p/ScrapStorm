// Original ScrapStorm world-space floor materials.
// Repeating panel scale is metrical, not UV dependent. Five materials use one
// shader variant; all detail is deterministic with no texture downloads.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.16, 0.19, 0.23, 1.0);
uniform vec4 accent_color : source_color = vec4(0.29, 0.34, 0.38, 1.0);
uniform vec4 seam_color : source_color = vec4(0.06, 0.08, 0.10, 1.0);
uniform int sector_style : hint_range(0, 4) = 0;
uniform float tile_scale : hint_range(0.3, 8.0) = 2.5;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.75;
uniform float metalness : hint_range(0.0, 1.0) = 0.15;

varying vec3 world_position;

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 uv) {
    vec2 i = floor(uv);
    vec2 f = fract(uv);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash21(i), hash21(i+vec2(1.0,0.0)), f.x),
               mix(hash21(i+vec2(0.0,1.0)), hash21(i+vec2(1.0,1.0)), f.x), f.y);
}
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec2 p = world_position.xz;
    vec2 tile = p/tile_scale;
    vec2 cell = floor(tile);
    float wear = vnoise(p*0.37) * 0.58 + vnoise(p*3.8)*0.30 + vnoise(p*16.0)*0.12;
    float salt = hash21(cell);
    vec3 c = mix(base_color.rgb, accent_color.rgb, clamp(wear*.75 + salt*.12, 0.0, 1.0));
    vec2 f = fract(tile);
    float panel_edge = min(min(f.x, 1.0-f.x), min(f.y, 1.0-f.y));
    float seam = 1.0-smoothstep(0.009, 0.025, panel_edge);
    float lip = smoothstep(0.016, 0.029, panel_edge)*(1.0-smoothstep(0.039,0.063,panel_edge));

    if (sector_style == 0) {
        // Oxidised city plating; seam, chamfer lip and shallow maintenance wear.
        c = mix(c,seam_color.rgb,seam*.71);
        c += lip*.015;
        float avenue=1.0-smoothstep(6.72,7.02,abs(p.x));
        c *= mix(1.01,0.72,avenue);
        float edge_wear=smoothstep(.72,.96,vnoise(p*2.8));
        c += edge_wear*.008*accent_color.rgb;
        float groove = 1.0-smoothstep(0.014,0.032,abs(fract(tile.x*5.0)-0.5));
        c *= 1.0-groove*0.055*step(0.68,salt);
    } else if (sector_style == 1) {
        // Fine wind ripple over coarse deposits; no identical metal tiles.
        float strata=vnoise(p*.18);float deposit=vnoise(p*.78);
        float rippled = sin(p.y*7.5 + sin(p.x*.38)*2.5 + strata*3.2);
        c=mix(base_color.rgb,accent_color.rgb,.13+strata*.46+deposit*.25);
        c *= .93 + rippled*.055;
        c=mix(c,seam_color.rgb,.18*smoothstep(.68,.98,deposit));
        c = mix(c,seam_color.rgb,.16*smoothstep(.91,.99,vnoise(p*13.0)));
    } else if (sector_style == 2) {
        // Angular ice fractures and blue crystalline plate boundaries.
        float ice1 = abs(fract(tile.x + tile.y*.59 + vnoise(tile*.71)*.13)-.5);
        float ice2 = abs(fract(tile.x*.84-tile.y*1.07 + vnoise(tile*.8)*.10)-.5);
        float fracture = 1.0-smoothstep(.004,.021,min(ice1,ice2));
        c = mix(c,seam_color.rgb,fracture*.66);
        float rim = smoothstep(.025,.035,min(ice1,ice2))*(1.0-smoothstep(.044,.065,min(ice1,ice2)));
        c += rim*.027;
    } else if (sector_style == 3) {
        // Riveted catwalk ribbing; longitudinal anti-slip ridges and sump stains.
        float rib = 1.0-smoothstep(.035,.10,abs(fract(p.x*3.5+p.y*.55)-.5));
        float rib2 = 1.0-smoothstep(.035,.10,abs(fract(p.x*3.5-p.y*.55)-.5));
        float pattern = (rib+rib2)*.5;
        float stain = smoothstep(.59,.91,vnoise(p*.22));
        float crossrib=1.-smoothstep(.07,.16,abs(fract(p.y*1.4)-.5));
        float panelJoint=1.-smoothstep(.016,.038,abs(fract(p.x/3.1)-.5));
        c=mix(base_color.rgb,accent_color.rgb,.22+.22*hash21(vec2(floor(p.x/3.1),0)));
        c *= 1.0-.16*pattern-.16*stain-.23*crossrib;
        c = mix(c,seam_color.rgb,panelJoint*.63);
    } else {
        // Interlocking orbital hull panels and thermal streaks.
        vec2 q = vec2(tile.x+floor(tile.y)*.5,tile.y);
        vec2 b = fract(q);
        float edge = min(min(b.x,1.0-b.x),min(b.y,1.0-b.y));
        float weld = 1.0-smoothstep(.008,.025,edge);
        float alloy = smoothstep(.42,.8,hash21(floor(q)));
        c *= mix(.88,1.12,alloy);
        c = mix(c,seam_color.rgb,weld*.82);
        float thermal = vnoise(vec2(p.x*1.8,p.y*.12));
        c *= .91 + thermal*.14;
    }
    ALBEDO = c;
    ROUGHNESS = clamp(roughness_value + (wear-.5)*.14, .28, 1.0);
    METALLIC = metalness;
}

// Low-overdraw localized atmospheric beam for Compatibility. This is a
// stylized additive cone, not a claim of volumetric fog support on mobile.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 light_tint : source_color = vec4(.85,.48,.17,1.0);
uniform float strength : hint_range(0.0,.14) = .065;
void fragment() {
    float face = pow(clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),1.7);
    float fade = smoothstep(.04,.23,UV.y)*(1.0-smoothstep(.78,1.0,UV.y));
    float dust = .92 + .08*sin(UV.y*39.0 + UV.x*18.8496 + TIME*.7);
    ALBEDO = light_tint.rgb;
    ALPHA = strength*face*fade*dust;
}

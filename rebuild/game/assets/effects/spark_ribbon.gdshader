shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float intensity : hint_range(0.0,1.0) = 1.0;
varying vec4 vertex_tint;
void vertex() {
 vertex_tint = COLOR;
}
void fragment() {
 ALBEDO = vertex_tint.rgb;
 ALPHA = vertex_tint.a * intensity;
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
// Original fictional plasma shell. Two traveling longitudinal bands plus
// an azimuthal filament, with bounded analytic arithmetic (no extra texture).
uniform vec4 tint : source_color = vec4(1.0, 0.26, 0.54, 1.0);
void vertex() {
	float y = clamp(UV.y, 0.0, 1.0);
	float throat = smoothstep(0.0, 0.12, y) * (1.0 - smoothstep(0.88, 1.0, y));
	float ripple = 0.91 + 0.07 * sin(31.4159 * y - TIME * 15.0)
		+ 0.035 * sin(UV.x * 25.1327 + y * 50.0 - TIME * 20.0);
	VERTEX.xz *= mix(0.62, ripple, throat);
}
void fragment() {
	float u = UV.x * 6.2831853;
	float y = UV.y;
	float bands = pow(max(0.0, sin(y * 54.0 - TIME * 22.0)), 6.0);
	float thread = pow(max(0.0, cos(u * 3.0 + y * 30.0 - TIME * 16.0)), 5.0);
	float braid = pow(max(0.0, sin(u * 5.0 - y * 23.0 - TIME * 10.0)), 7.0);
	float intensity = 0.38 + 0.32 * bands + 0.30 * thread + 0.10 * braid;
	float peak = clamp(bands * 0.60 + thread * 0.55, 0.0, 1.0);
	ALBEDO = mix(tint.rgb * vec3(0.85, 0.68, 0.80), vec3(1.0, 0.82, 0.94), peak);
	ALPHA = clamp(intensity, 0.0, 0.91);
}

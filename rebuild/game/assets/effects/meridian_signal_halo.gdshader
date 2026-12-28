shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying float span;
uniform float signal_clock = 0.0;
void vertex() {
	span = length(MODEL_MATRIX[1].xyz);
}
void fragment() {
	// One coherent travelling packet from a to b, with world-distance speed.
	float distance_m = (1.0-UV.y)*span;
	float phase = fract(distance_m*0.095-signal_clock*0.54);
	float packet = 1.0-smoothstep(0.075,0.25,abs(phase-0.28));
	float tail = 1.0-smoothstep(0.03,0.20,abs(phase-0.56));
	float intensity = clamp(packet*0.8+tail*0.18,0.0,1.0);
	ALBEDO = mix(vec3(0.22,0.53,0.68),vec3(0.63,0.89,0.96),intensity);
	ALPHA = 0.085+0.17*intensity;
}

shader_type spatial;
render_mode cull_disabled;
// Alternating blocks along a road strip. UV.y is meters along the strip.
uniform vec4 color_a : source_color = vec4(0.88, 0.2, 0.17, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.96, 0.86, 1.0);
uniform float block = 3.0; // meters per block

void fragment() {
	float s = step(0.5, fract(UV.y / (block * 2.0)));
	ALBEDO = mix(color_a.rgb, color_b.rgb, s);
	ROUGHNESS = 0.8;
}

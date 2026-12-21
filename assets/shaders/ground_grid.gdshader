shader_type spatial;
// Flat color with a world-space grid, so speed is easy to see on plain ground.
uniform vec4 color : source_color = vec4(0.25, 0.27, 0.32, 1.0);
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float cell = 10.0; // meters between lines
uniform float line_width = 0.12; // meters
uniform float line_strength : hint_range(0.0, 1.0) = 0.18;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d = abs(fract(world_pos.xz / cell - 0.5) - 0.5) * cell;
	vec2 w = fwidth(world_pos.xz);
	vec2 l = 1.0 - smoothstep(vec2(line_width), vec2(line_width) + w * 1.5, d);
	ALBEDO = mix(color.rgb, line_color.rgb, max(l.x, l.y) * line_strength);
	ROUGHNESS = 0.95;
}

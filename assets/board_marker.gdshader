shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform int shape; // 0 wash, 1 square outline, 2 dot, 3 ring

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float radius = length(q);
	float distance_to_edge = max(q.x, q.y) - 0.98;
	if (shape == 1) {
		distance_to_edge = abs(max(q.x, q.y) - 0.91) - 0.041;
	} else if (shape == 2) {
		distance_to_edge = radius - 0.235;
	} else if (shape == 3) {
		distance_to_edge = abs(radius - 0.86) - 0.068;
	}
	float aa = max(fwidth(distance_to_edge), 0.001);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0 - smoothstep(-aa, aa, distance_to_edge));
}

shader_type spatial;

// Recessed, woven lining in each wooden capture tray.
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}
void fragment() {
	float fiber = fract(52.982 * fract(dot(floor(p * 26.0), vec2(0.0671, 0.00584))));
	vec2 edge = vec2(2.02, 8.15) - abs(p);
	float distance = min(edge.x, edge.y);
	float stitch = abs(distance - 0.12);
	float trim = 1.0 - smoothstep(0.008, 0.008 + fwidth(stitch), stitch);
	vec2 corner = abs(edge - vec2(0.22));
	float ornament = abs(corner.x + corner.y - 0.13);
	trim = max(trim, 1.0 - smoothstep(0.012, 0.012 + fwidth(ornament), ornament));
	vec3 velvet = vec3(0.038, 0.003, 0.008) * (0.965 + 0.07 * fiber);
	velvet *= 0.5 + 0.5 * smoothstep(0.0, 0.65, distance);
	ALBEDO = mix(velvet, vec3(0.46, 0.26, 0.075), trim);
	ROUGHNESS = mix(0.92, 0.46, trim);
	SPECULAR = 0.17;
	RIM = 0.13;
	RIM_TINT = 0.9;
}

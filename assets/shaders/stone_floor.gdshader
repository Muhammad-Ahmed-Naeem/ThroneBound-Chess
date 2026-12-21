shader_type spatial;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}
void fragment() {
	vec2 cell = floor(p / 4.0);
	vec2 edge = 2.0 - abs(mod(p, 4.0) - 2.0);
	float grout = smoothstep(0.01, 0.08, min(edge.x, edge.y));
	float warmth = fract(52.982 * fract(dot(cell, vec2(0.0671, 0.00584))));
	vec3 slate = mix(vec3(0.003, 0.004, 0.007), vec3(0.008, 0.008, 0.012), warmth);
	ALBEDO = mix(vec3(0.001), slate, grout);
	SPECULAR = 0.14;
	ROUGHNESS = 0.78 + 0.18 * warmth;
}

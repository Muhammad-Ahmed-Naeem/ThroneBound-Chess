shader_type spatial;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}
void fragment() {
	vec2 cell = mod(p, 2.0) - 1.0;
	float radius = length(cell);
	float aa = fwidth(radius);
	float rim = 1.0 - smoothstep(0.008, 0.008 + aa, abs(radius - 0.78));
	rim *= 1.0 - step(8.0, abs(p.y));
	vec3 slate = mix(vec3(0.011, 0.011, 0.019), vec3(0.022, 0.021, 0.034), smoothstep(0.0, 0.8, radius));
	ALBEDO = mix(slate, vec3(0.062, 0.048, 0.035), rim);
	ROUGHNESS = 0.9;
	SPECULAR = 0.06;
}

shader_type spatial;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}
float pores(vec2 at) {
	vec2 u = fract(at);
	u = u*u*(3.0-2.0*u);
	float s = dot(floor(at), vec2(1.0, 113.0));
	vec4 n = fract(sin(s + vec4(0.0,1.0,113.0,114.0))*4375.35);
	return mix(mix(n.x,n.y,u.x),mix(n.z,n.w,u.x),u.y);
}

void fragment() {
	vec2 cell = floor(p / 4.0);
	vec2 edge = 2.0 - abs(mod(p, 4.0) - 2.0);
	float grout = smoothstep(0.01, 0.08, min(edge.x, edge.y));
	float warmth = fract(52.982 * fract(dot(cell, vec2(0.0671, 0.00584))));
	vec3 slate = mix(vec3(0.012, 0.013, 0.021), vec3(0.024, 0.025, 0.036), warmth);
	vec2 grain = p + cell*19.0;
	float stone = pores(grain*1.82) + 0.51*pores(grain*4.1) + 0.33*pores(grain*15.8);
	ALBEDO = mix(vec3(0.002), slate*(0.48 + stone*0.44), grout);
	// Woven runners between the table and each of the two end windows.
	float x = abs(p.x);
	if (x < 4.8) {
		float braid = abs(x - 4.13) + abs(fract(p.y * 0.68) - 0.5) * 0.80;
		float edging = min(abs(x - 4.64), abs(x - 3.56));
		float gold = 1.0 - smoothstep(0.032, 0.083, min(edging, abs(braid - 0.40)));
		ALBEDO = mix(vec3(0.09,0.006,0.014),vec3(0.32,0.18,0.06),gold) * (0.7 + 0.24*stone);
	}
	SPECULAR = 0.14;
	ROUGHNESS = 0.78 + 0.18 * warmth;
}

shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

// Unit sphere centered on the wick. Only the tip bends freely in the draft.
uniform vec3 flame_tint = vec3(1.0);
varying float height;
varying float heat;

void vertex() {
	vec2 origin = MODEL_MATRIX[3].xz;
	float seed = dot(origin, vec2(8.73, 2.13));
	float t = TIME;
	float draft = sin(3.9*t + origin.x * 0.32) + 0.42*sin(8.2*t + origin.y);
	float ripple = sin(11.7*t + seed) + 0.54*sin(19.9*t + 3.2*seed);
	float h = clamp(VERTEX.y * 0.5 + 0.5, 0.0, 1.0);
	height = h;
	heat = 1.0 + 0.12*ripple;
	float taper = 1.32 - 1.23*h;
	VERTEX.xz *= taper * (1.0 - 0.08*ripple);
	VERTEX.y = h * (1.0 + 0.12*ripple + 0.07*draft);
	VERTEX.x += h*h * (0.94*draft + 0.51*ripple);
	VERTEX.z += h*h * (0.42*sin(7.3*t + seed + h) + 0.48*cos(4.3*t));
}

void fragment() {
	float core = smoothstep(0.01, 0.88, abs(dot(normalize(NORMAL), VIEW)));
	float middle = smoothstep(0.06, 0.32, height) * (1.0 - smoothstep(0.43, 1.0, height));
	vec3 hot = mix(vec3(1.0, 0.165, 0.009), vec3(1.0, 0.82, 0.34), core*middle);
	vec3 base = mix(vec3(0.13, 0.20, 0.52), hot, smoothstep(0.0, 0.20, height));
	ALBEDO = flame_tint * base * (1.25 + 5.6*middle) * heat;
}

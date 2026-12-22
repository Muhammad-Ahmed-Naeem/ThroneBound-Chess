shader_type spatial;
render_mode unshaded;

// Three leaded lancets and a rose window with radial stone tracery.
float hash(vec2 p) {
	return fract(53.714 * fract(dot(p, vec2(0.0671,0.00584))));
}
float band(float d, float width, float aa) {
	return 1.0 - smoothstep(width-aa, width+aa, abs(d));
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 1.0)) * vec2(10.0, -18.0);
	float arch = abs(p.x) / 4.7 + pow(max(p.y - 11.0, 0.0) / 6.7, 2.0);
	float aa = clamp(fwidth(p.x) * 0.58, 0.013, 0.095);
	if (arch > 1.0) { discard; }
	vec3 lead = vec3(0.005, 0.007, 0.014);
	vec3 amber = vec3(0.49, 0.235, 0.069);
	vec3 ruby = vec3(0.20, 0.033, 0.039);
	vec3 blue = vec3(0.053, 0.116, 0.237);
	float x = mod(p.x + 1.48, 2.96) - 1.48;
	vec2 grid = vec2(x + p.y*0.71, x - p.y*0.71)*1.2;
	float variation = hash(floor(grid));
	float grain = hash(floor(p*13.0));
	float texture_light = (0.63 + variation*0.53 + grain * 0.26);
	vec2 joints = abs(fract(grid)-0.5);
	vec3 glass = mix(blue, vec3(0.15,0.34,0.5),variation*variation);
	glass = mix(glass, amber, 0.65*band(length(joints-0.5),0.17,aa));
	glass = mix(glass, lead, band(max(joints.x,joints.y)-0.5,0.038,aa));
	float lane = max(abs(x)*0.79, max(p.y-6.5,0.0)*0.37 + pow(abs(x)*0.71,2.0));
	glass = mix(glass, ruby, smoothstep(0.72,0.78,lane));
	glass = mix(glass, amber, band(lane-0.87,0.034,aa));
	glass = mix(glass, lead, smoothstep(0.91,0.98,lane));
	vec2 rose = p - vec2(0.0,12.03);
	float r = length(rose);
	if (r < 2.91) {
		float wedge = mod(atan(rose.y,rose.x) + PI/12.0,PI/6.0) - PI/12.0;
		vec2 petal = vec2(cos(wedge),sin(wedge))*r;
		float lens = length((petal-vec2(1.46,0.0))*vec2(0.48,1.0));
		glass = mix(blue*0.68,lead,smoothstep(2.6,2.75,r));
		glass = mix(glass, lead, band(lens-0.43,0.097,aa));
		glass = mix(glass, ruby, band(lens,0.335,aa));
		glass = mix(glass, amber, band(lens-0.25,0.045,aa));
		glass = mix(glass, blue*1.85, band(lens,0.16,aa));
		glass = mix(glass, lead, band(r-0.62,0.09,aa) + band(r-2.46,0.106,aa));
		glass = mix(glass, amber, band(r-2.67,0.046,aa) + band(r-0.45,0.055,aa));
		glass = mix(glass, amber, band(r,0.24,aa));
	}
	ALBEDO = glass * texture_light * smoothstep(0.9,11.0,p.y)*0.71;
}

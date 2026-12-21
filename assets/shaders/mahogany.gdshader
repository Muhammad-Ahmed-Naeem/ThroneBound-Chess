shader_type spatial;
varying vec3 p;

void vertex() {
	p = VERTEX;
}
void fragment() {
	float grain = (p.z + p.y) * 12.0 + 0.4 * sin(p.x * 0.63 + p.z) + 0.18 * cos(p.x * 1.172);
	float bands = sin(grain + 1.5 * sin(grain * 0.67)) * 0.12 + sin(3.27 * grain) * 0.04;
	ALBEDO = vec3(0.051,0.016,0.008) * (1.0 + bands);
	ROUGHNESS = 0.59 + 0.24 * bands;
	SPECULAR = 0.18;
}

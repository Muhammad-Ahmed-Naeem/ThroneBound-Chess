shader_type spatial;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 grain = texture(wood, UV).rgb;
	ALBEDO = grain * 0.72 + vec3(0.025, 0.021, 0.024);
	ROUGHNESS = 0.84;
	SPECULAR = 0.14;
}

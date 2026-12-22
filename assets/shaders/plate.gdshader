shader_type spatial;

// Use the steel's original microrelief and finish. A thin, dull oxide layer
// broadens the tiny, very bright highlights from the nearby candle clusters.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform sampler2D tooling : hint_normal, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 orm = texture(finish, UV).rgb;
	vec3 base = texture(paint, UV).rgb;
	vec3 normal = texture(tooling, UV).rgb;
	float oxide = mix(.03, .23, orm.b);
	ROUGHNESS = min(.96, orm.g + (1. - orm.g)*oxide);
	METALLIC = orm.b * .91;
	AO = orm.r;
	ALBEDO = base * vec3(.38,.39,.40);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = .84;
}

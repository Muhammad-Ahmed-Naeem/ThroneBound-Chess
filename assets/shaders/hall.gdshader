shader_type spatial;
varying vec3 room;

void vertex() {
	room = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(7.0, 0.0, 7.0);
}

void fragment() {
	float x = abs(room.x) > abs(room.z) ? room.z : room.x;
	float y = room.y;
	vec2 stone = vec2(x + 2.0 * mod(floor(y / 1.8), 2.0), y);
	vec2 joints = abs(mod(stone, vec2(4.0, 1.8)) - vec2(2.0, 0.9));
	float edge = min(2.0 - joints.x, 0.9 - joints.y);
	float light = 0.42 + 0.58 * smoothstep(0.0, 0.12, edge);
	float tile = abs(mod(x, 14.0) - 7.0);
	vec2 block = floor(stone / vec2(4.0, 1.8));
	float tone = fract(sin(dot(block, vec2(71.2, 91.7))) * 771.1);
	float grain = fract(sin(dot(floor(stone * 17.0), vec2(63.2, 85.7))) * 415.2);
	vec3 color = vec3(0.042, 0.042, 0.054) * light * (0.68 + 0.35*tone + 0.12*grain);
	if (tile < 1.65 && y > tile - 4.0 && y < 9.0) {
		float fold = cos(tile * 8.0);
		float piping = abs(tile - 1.49);
		float hem = abs(y - tile + 3.65);
		float diamond = abs(tile + abs(y - 1.0) * 0.58 - 1.04);
		float gold = 1.0 - smoothstep(0.035, 0.07, min(min(piping, hem), diamond));
		color = mix(vec3(0.08, 0.005, 0.009), vec3(0.38, 0.21, 0.07), gold) * (0.65 + 0.35 * fold);
	}
	ALBEDO = color * (0.34 + 0.66 * smoothstep(-9.0, 3.0, y));
	ROUGHNESS = 0.92;
	SPECULAR = 0.07;
}

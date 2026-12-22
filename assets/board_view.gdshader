shader_type canvas_item;
render_mode unshaded;
uniform sampler2D board : hint_screen_texture, filter_nearest, repeat_disable;

// Files increase along world +X, which projects left when looking down +Z.
// Reflect only the 3D layer, before drawing the HUD.
void fragment() {
	vec2 p = SCREEN_UV * 2.0 - 1.0;
	vec3 color = textureLod(board, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y), 0.0).rgb;
	// Soften the bright glass directly behind the turn and check text.
	float shade = (1.0 - smoothstep(0.03,0.16,SCREEN_UV.y)) * (1.0 - smoothstep(0.13,0.44,abs(p.x)));
	color *= 1.0 - 0.64 * shade;
	COLOR = vec4(color * (1.0 - 0.36 * smoothstep(0.62, 1.85, dot(p, p))), 1.0);
}

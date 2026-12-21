shader_type canvas_item;
render_mode unshaded;

uniform float shade_end = 0.63;
void fragment() {
	float side = 1.0 - smoothstep(shade_end - 0.32, shade_end, UV.x);
	float vignette = smoothstep(0.3, 0.86, length((UV - vec2(0.64,0.51))*vec2(1.1,1.0)));
	float shade = 0.95 * side + (1.0 - side) * (0.69 * vignette + 0.32 * smoothstep(0.7,1.0,UV.y));
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.0671,0.00584))));
	COLOR = vec4(vec3(0.029,0.029,0.038) + (grain-0.5) * 0.012, shade);
}

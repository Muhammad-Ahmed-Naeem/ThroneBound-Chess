shader_type spatial;

// Project the scans over the mouldings in object space. Matching tangent
// directions keep mortar recessed on both faces of a corner.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.42,0.43,0.47);
uniform float span = 18.0;
uniform float bump = 0.83;
uniform float sheen = 0.0;
uniform bool planks = false;
uniform bool flagstones = false;

varying vec3 local;
varying vec3 object_normal;
varying float altitude;

void vertex() {
	local = VERTEX;
	object_normal = NORMAL;
	altitude = (MODEL_MATRIX * vec4(VERTEX,1.0)).y;
}

void fragment() {
	vec3 p = local / span;
	vec3 n = normalize(object_normal);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= max(dot(w, vec3(1.0)), 0.0001);
	vec2 x = p.zy * vec2(1.0,-1.0);
	vec2 y = p.xz;
	vec2 z = p.xy * vec2(1.0,-1.0);
	vec3 color = texture(stone,x).rgb*w.x + texture(stone,y).rgb*w.y + texture(stone,z).rgb*w.z;
	vec3 mask = texture(arm,x).rgb*w.x + texture(arm,y).rgb*w.y + texture(arm,z).rgb*w.z;
	vec2 a = texture(relief,x).rg*2.0-1.0;
	vec2 b = texture(relief,y).rg*2.0-1.0;
	vec2 c = texture(relief,z).rg*2.0-1.0;
	vec3 grad = vec3(0.0,-a.y,a.x)*w.x + vec3(b.x,0.0,b.y)*w.y + vec3(c.x,-c.y,0.0)*w.z;
	grad -= dot(n,grad)*n;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*grad*bump);
	float value = dot(color,vec3(0.27,0.62,0.11));
	color = mix(vec3(value),color,planks ? 0.73 : 0.19);
	float damp = 0.69 + 0.31*smoothstep(-16.5,-6.0,altitude);
	ALBEDO = color * tint * damp;
	AO = mask.r * mask.r;
	if (flagstones) {
		// Fixed table and feet on the upper landing cast a broad contact shadow.
		vec2 d = abs(local.xz);
		float edge = max(d.x-13.0,d.y-8.5);
		float foot = length(d-vec2(12.0,8.0));
		float pedestal = length(d-vec2(14.26,10.75));
		float contact = mix(.22, 1.0, smoothstep(.71, 1.48, pedestal));
		float occlusion = (.43+.57*smoothstep(-1.5,2.0,edge))*smoothstep(.3,1.88,foot)*contact;
		ALBEDO *= mix(1.0,occlusion,smoothstep(-10.0,-9.55,altitude));
	}
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = clamp(mask.g*0.83+0.14-sheen,0.27,0.97);
	SPECULAR = planks ? 0.46 : 0.28;
}

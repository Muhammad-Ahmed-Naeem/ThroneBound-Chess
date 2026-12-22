shader_type spatial;
render_mode cull_disabled;

uniform bool enamel = false;
uniform bool embroidered = true;
uniform bool opposing = false;

// Stitched chevron, lozenge and crown. The two courts use different threads.
float segment(vec2 p,vec2 a,vec2 b) {
	vec2 ab = b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
void fragment() {
	vec2 p = vec2(abs(UV.x-0.5)*2.0, (UV.y-0.43)*(enamel?2.5:6.2));
	float weave = fract(52.982 * fract(dot(floor(UV*vec2(357.0,789.0)),vec2(.0671,.00584))));
	float piping = min(abs(p.x-.87),abs(p.x-.94));
	float diadem = segment(p,vec2(0,-.41),vec2(.19,-.05));
	diadem = min(diadem,segment(p,vec2(.19,-.05),vec2(.52,-.24)));
	diadem = min(diadem,segment(p,vec2(.52,-.24),vec2(.37,.18)));
	diadem = min(diadem,segment(p,vec2(.37,.18),vec2(0,.18)));
	diadem = min(diadem,segment(p,vec2(.38,.28),vec2(0,.28)));
	diadem = min(diadem,abs(length(p-vec2(.54,-.33))-.042));
	diadem = min(diadem,abs(dot(abs(p-vec2(0,-.55)),vec2(1,.73))-.072));
	if (!enamel) {
		diadem = min(diadem,abs(p.x+abs(p.y)*.62-.69)*.85);
		piping = min(piping,abs(UV.y-.915)*5.0);
	}
	float width = min(.05, fwidth(p.x)+fwidth(p.y)*.4);
	float stitch = 1.0-smoothstep(.017,.019+width,min(piping,embroidered ? diadem : 1.0));
	vec3 velvet = opposing?vec3(.018,.009,.014):vec3(.055,.0025,.005);
	vec3 braid = opposing?vec3(.235,.18,.117):vec3(.25,.135,.053);
	ALBEDO = mix(velvet,braid,stitch)*(.83+.31*weave);
	METALLIC = enamel ? .59 : .34*stitch;
	ROUGHNESS = (enamel?.4:.89) - .17*stitch+.11*weave;
	RIM = enamel ? .0 : .09;
	RIM_TINT = .9;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

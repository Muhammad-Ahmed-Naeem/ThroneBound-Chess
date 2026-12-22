shader_type spatial;
render_mode unshaded;

// Glazing lives behind actual mouldings. Muted daylight graduates toward
// the vault. The lower panes catch much less sky than the rose does.
float hash(vec2 p) {
	return fract(53.714 * fract(dot(p,vec2(.0671,.00584))));
}
void fragment() {
	vec2 p = vec2((UV.x-.5)*10.5, (1.-UV.y)*21.4-7.9);
	float a = abs(p.x);
	float height = p.y;
	float alley = mod(p.x+1.68,3.36)-1.68;
	float inset = abs(alley)/1.68+pow(max(0.,(height-1.42)/2.74),2.);
	vec2 q = p-vec2(0,6.85);
	float radius = length(q);
	float theta = atan(q.y,q.x);
	float w = min(.1,fwidth(p.x)*.65);
	vec3 lead = vec3(.003,.004,.005);
	vec3 glass = vec3(.20,.237,.27);
	vec2 lattice = vec2(alley+.55*p.y,alley-.55*p.y)*1.91;
	vec2 lozenge = abs(fract(lattice)-.5);
	float bar = smoothstep(.39-w,.44+w,max(lozenge.x,lozenge.y));
	float glint = hash(floor(lattice));
	vec3 color = mix(glass * (.34+.66*glint),lead,bar);
	if (inset > .82) { color = vec3(.25,.14,.05); }
	if (inset > .9 || height < -7.3) { color = lead; }
	if (radius < 3.36) {
		float d = mod(theta + 3.14159/12.,3.14159/6.)-3.14159/12.;
		float petal = length((vec2(cos(d),sin(d))*radius-vec2(1.96,0.))*vec2(.38,1.));
		color = mix(vec3(.22,.155,.073),glass*1.26,smoothstep(.17,.37,petal));
		if (petal>.39) { color = glass*.33; }
		if (abs(petal-.28)<.043 || abs(petal-.46)<.05) { color = lead; }
		if (radius < .91) { color = mix(glass,vec3(.36,.207,.083), step(.48,radius)); }
		color *= (.68+.55*glint)*(1.-bar*.72);
	}
	float dust = .83+.33*hash(floor(p*23.));
	ALBEDO = color * dust * (.14+.85*smoothstep(-6.,9.,height));
}

shader_type spatial;
render_mode unshaded;
uniform float variant = 0.;
void fragment() {
	// Decorative test programmes on the showroom monitors. No game or price feed.
	vec2 p = UV;
	float a = max(fwidth(p.y),.004);
	vec3 blue = vec3(.06,.13,.25);
	vec3 accent = mix(vec3(.2,.89,.81),vec3(.87,.44,.91),mod(variant,2.));
	vec3 ink = mix(blue, vec3(.17,.26,.45), p.y);
	vec2 d = (p-vec2(.51,.5))*vec2(1.78,1.);
	float ring = length(d);
	if (variant < 2.) {
		float l = .61-.37*p.x+.114*sin(p.x*14.+variant)+.061*cos(p.x*37.);
		float y = p.y-l;
		vec2 grid = abs(fract(p*vec2(12.,7.))-.5);
		ink += .065*(1.-smoothstep(.012,.084,min(grid.x,grid.y)));
		ink += .26*accent*smoothstep(-a,a,y);
		ink = mix(ink,accent,1.-smoothstep(.01,.01+a*1.6,abs(y)));
	} else {
		ink += .31 * accent * exp(-ring*3.);
		ink = mix(ink,accent,1.-smoothstep(.013,.013+a,abs(ring-.286)));
		ink += .72*accent*(1.-smoothstep(.031,.031+a,abs(d.y-.128*sin(d.x*13.))))*step(ring,.226);
	}
	if (p.y < .115 || p.y > .905) {
		ink = blue;
		if (abs(p.y-.058)<.016 && p.x>.051 && p.x<.39 && fract(p.x*8.)<.81) ink=accent;
	}
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(ink,vec3(2.2));
}

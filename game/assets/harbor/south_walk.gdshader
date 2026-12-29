shader_type spatial;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

float grain(vec2 q) {
	vec3 f = fract(vec3(q.xyx)*vec3(.129,.137,.178));
	f += dot(f,f.zxy+23.11);
	return fract((f.x+f.y)*f.z);
}

void fragment() {
	float aa = max(.001, .43*length(fwidth(p)));
	float r = length(p-vec2(-35.,39.));
	float stage = length(p-vec2(1.5,51.2));
	bool timber = p.y >= 52.8 && p.x < -29. || stage < 3.93;
	vec2 cell = timber ? vec2(3.2,.218) : vec2(.74,.375);
	vec2 t = p/cell;
	t.x += floor(t.y)*.5;
	float v = grain(floor(t));
	vec2 f = (.5-abs(fract(t)-.5))*cell;
	float joint = 1.-smoothstep(.006-aa,.006+aa,min(f.x,f.y));
	float grit = (grain(floor(p*156.))-.5)*(1.-smoothstep(.003,.015,aa));
	vec3 base = mix(vec3(.76,.68,.56),vec3(.83,.74,.635),v);
	if (timber) {
		float veins = sin(101.*p.y + sin(p.x*6.)*1.7 + 18.*v);
		base = mix(vec3(.57,.31,.19),vec3(.84,.57,.33),v) + .022*veins;
	}
	float stripe = min(abs(r-5.24), abs(r-3.04));
	stripe = min(stripe,abs(stage-4.23));
	base = mix(base,vec3(.175,.397,.386),1.-smoothstep(.19-aa,.19+aa,stripe));
	base = mix(base,vec3(.99,.76,.41),1.-smoothstep(.035-aa,.035+aa,abs(stripe-.12)));
	base *= 1.-.34*joint*(1.-smoothstep(.014,.076,aa))+.107*grit;
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base,vec3(2.2));
	ROUGHNESS = (timber ? .62 : .73) + .11*v;
}

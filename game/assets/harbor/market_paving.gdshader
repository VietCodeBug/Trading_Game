shader_type spatial;

// Metres on the existing sidewalk slab. Ease out the joints below pixel size.
varying vec2 pavement;

void vertex() {
	pavement = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - vec2(25., 35.);
}

float grain(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 p = pavement;
	float aa = max(length(fwidth(p))*.42, .001);
	float band = abs(abs(p.x)-2.46);
	vec2 tile = p / vec2(.68, .34);
	tile.x += .5 * mod(floor(tile.y), 2.);
	vec2 edge = (.5-abs(fract(tile)-.5))*vec2(.68,.34);
	float joint = min(edge.x, edge.y);
	float variation = grain(floor(tile));
	float mottling = sin(p.x*4.+sin(p.y*3.))*cos(p.y*2.5+p.x);
	vec3 sand = vec3(.735,.646,.542);
	vec3 slate = vec3(.19,.355,.36);
	vec3 clay = vec3(.68,.36,.235);
	vec3 shell = vec3(.89,.77,.54);
	vec3 base = mix(sand, vec3(.575,.49,.433), smoothstep(2.51,2.59,abs(p.x)));
	base = mix(base, clay, 1.-smoothstep(.14-aa,.14+aa,band));
	base = mix(base, shell, 1.-smoothstep(.076-aa,.076+aa,band));
	base = mix(base, slate, 1.-smoothstep(.048-aa,.048+aa,band));

	// Eight-point compass inlay, aligned to the axis of the tower and the pier.
	float r = length(p);
	float mask = 1.-smoothstep(1.26-aa,1.26+aa,r);
	float angle = atan(p.y,p.x+.00001);
	float a = mod(angle+.392699, .785398)-.392699;
	float tip = .8+.17*cos(4.*angle);
	float star = r*(cos(a)+abs(sin(a))*3.45)-tip;
	vec3 mosaic = mix(shell, slate, smoothstep(1.0-aa,1.0+aa,r));
	mosaic = mix(mosaic, clay, smoothstep(1.19-aa,1.19+aa,r));
	mosaic = mix(mosaic, shell, smoothstep(.88-aa,.88+aa,cos(32.*angle))*step(1.06,r)*step(r,1.14));
	mosaic = mix(mosaic, mix(slate,clay,smoothstep(-aa,aa,a)), 1.-smoothstep(-aa,aa,star));
	base = mix(base, mosaic, mask);
	float gap = 1.-smoothstep(.004-aa,.004+aa,joint);
	float chips = grain(floor(p*145.))-.5;
	float detail = 1.-smoothstep(.002,.013,aa);
	base *= 1.+.119*(variation-.5)+.026*mottling+chips*.115*detail;
	base *= 1.-gap*(.36-.22*mask)*(1.-smoothstep(.009,.035,aa));
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2));
	ROUGHNESS = .74 + .16*variation - .15*mask;
}

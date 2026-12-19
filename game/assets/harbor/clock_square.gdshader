shader_type spatial;

// Local metres from the clock. Keep the outer paving flush across all approaches.
varying vec2 ground;
void vertex() {
	ground = VERTEX.xz;
}

float hash_tile(vec2 key) {
	vec3 p = fract(key.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float band(float d, float half_width, float aa) {
	return 1. - smoothstep(half_width-aa, half_width+aa, abs(d));
}

void fragment() {
	vec2 p = ground;
	float aa = max(length(fwidth(p))*.42, .001);
	float r = length(p);
	float a = atan(p.y, p.x + .00001);
	// Flare the approach towards the portico. An outer apron meets the reading benches.
	float avenue = abs(p.x + .6) - 2.67 - .23 * max(6.75 - p.y, 0.);
	float side = max(abs(p.y + .33) - 3.14, r - 7.12);
	if (r > 5.12 && (p.y < 2. || avenue > 0.) && (p.x < 0. || side > 0.)) {
		discard;
	}

	vec3 sand = vec3(.73,.63,.51);
	vec3 shell = vec3(.88,.778,.599);
	vec3 slate = vec3(.174,.341,.334);
	vec3 clay = vec3(.66,.335,.20);
	vec3 gold = vec3(.91,.60,.24);
	// Staggered lengths of stone on the straight, voussoirs around the tower.
	vec2 cell = p / vec2(.68,.34);
	cell.x += .5 * mod(floor(cell.y), 2.);
	vec2 scale = vec2(.68,.34);
	vec3 color = sand;
	if (r <= 5.12) {
		float row = r / .32;
		float blocks = 8. * max(1.,floor(floor(row) * .45 + .5));
		cell = vec2((a/TAU + .5) * blocks + mod(floor(row), 2.)*.5, row);
		scale = vec2(r*TAU/blocks,.32);
		color = mix(sand,shell,.16);
	} else {
		float border = p.y > 2. && avenue < side ? avenue + .21 : side + .21;
		color = mix(color, clay, band(border,.14,aa));
		color = mix(color, shell, band(border,.076,aa));
		color = mix(color, slate, band(border,.048,aa));
	}
	vec2 edge = (.5-abs(fract(cell)-.5))*scale;
	float mortar = band(min(edge.x,edge.y),.005,aa);
	float variation = hash_tile(floor(cell));
	// The hour inlays echo the copper roof and the trim at the market gate.
	float inlay = band(r-1.97,.155,aa);
	color = mix(color,clay,band(r-1.97,.194,aa));
	color = mix(color,slate,inlay);
	float angle = mod(a + PI/12., PI/6.) - PI/12.;
	float diamond = abs(r-1.97) + 1.66 * abs(angle) * r;
	color = mix(color,gold,band(diamond,.243,aa));
	color = mix(color,shell,band(diamond,.149,aa));
	color = mix(color,clay,band(r-4.80,.135,aa));
	color = mix(color,shell,band(r-4.80,.10,aa));
	color = mix(color,slate,band(r-4.80,.068,aa));
	color = mix(color,slate,band(r-5.09,.03,aa));
	float plinth = max(max(abs(p.x),abs(p.y)),dot(abs(p),vec2(.562)));
	color = mix(color,clay,band(plinth-1.22,.04,aa));
	color *= .43 + .57*smoothstep(.95,1.31,plinth);

	float detail = 1.-smoothstep(.002,.014,aa);
	float grain = hash_tile(floor(p*153.))-.5;
	color *= 1.+.144*(variation-.5)+.034*sin(p.x*4.+sin(p.y*3.))*cos(p.y*2.5+p.x)+grain*.128*detail;
	color *= 1.-mortar*.38*(1.-smoothstep(.009,.034,aa));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ROUGHNESS = .73 + .18*variation - .21*inlay;
}

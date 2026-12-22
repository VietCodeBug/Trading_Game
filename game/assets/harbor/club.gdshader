shader_type spatial;

uniform bool exterior = false;
uniform bool lights_on = true;
varying float opal;
varying float glazing;
varying float brass;
varying vec3 local;

void vertex() {
	// The kit exports linear colours. Classify glass and metal before conversion.
	vec3 c = COLOR.rgb;
	glazing = 1. - step(.012, distance(c, vec3(.021, .095, .162)));
	opal = step(.96, c.r) * step(.78, c.g) * (1. - step(.43, c.b));
	brass = step(.27, c.r) * (1. - step(.16, c.b)) * step(.065, c.g);
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = max(1.055 * pow(c, vec3(1. / 2.4)) - .055, vec3(0.));
	}
	local = VERTEX;
}

void fragment() {
	// Pool light around the two-metre sconce spacing without extra shadow lights.
	vec2 edge = vec2(9., 7.) - abs(local.xz);
	float coord = edge.x < edge.y ? local.z * sign(local.x) : -local.x * sign(local.z);
	float along = fract((coord + .5) * .5) * 2. - 1.;
	float pool = exp(-2.8 * along * along - 1.45 * pow(abs(local.y - 2.45), 2.));
	float wall = 1. - smoothstep(.18, .31, min(edge.x, edge.y));
	float base = mix(.48, 1., smoothstep(.0, .52, local.y));
	if (exterior) {
		wall = 0.;
		pool = 0.;
		base = .72 + .28 * smoothstep(2.95, 3.42, local.y);
	}
	vec3 glow = vec3(1., .62, .26) * wall * pool;
	ALBEDO = COLOR.rgb * base * (vec3(1. - .27 * wall) + glow);
	METALLIC = .32 * brass;
	ROUGHNESS = mix(.74, .31, max(brass, glazing));
	if (lights_on) {
		EMISSION = COLOR.rgb * (opal * 1.25 + brass * .12) + glow * .12;
		if (exterior) {
			EMISSION += vec3(.65, .31, .08) * glazing * (.56 + .32 * sin(local.y * 2.5));
		}
	} else {
		EMISSION = vec3(0.);
	}
}

shader_type spatial;

// The two light-channel tints in shop_interiors.py are reserved for diffusers.
varying float light_mask;
varying float metal_mask;

void vertex() {
	vec3 swatch = max(vec3(0.),1.055*pow(COLOR.rgb,vec3(1./2.4))-.055);
	float warm = distance(swatch,vec3(255.,219.,137.)/255.);
	float cold = distance(swatch,vec3(80.,214.,255.)/255.);
	light_mask = 1.-smoothstep(.015,.04,min(warm,cold));
	float steel = distance(swatch,vec3(147.,163.,171.)/255.);
	float brass = distance(swatch,vec3(217.,162.,79.)/255.);
	metal_mask = 1.-smoothstep(.015,.045,min(steel,brass));
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = swatch;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(.71,.32,metal_mask);
	METALLIC = metal_mask*.49;
	EMISSION = COLOR.rgb * light_mask * .72;
}

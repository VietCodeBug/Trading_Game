shader_type spatial;
render_mode unshaded;

// Use the same warm key and cool rim in every city weather and renderer.
uniform vec3 tint : source_color = vec3(1.);
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 c = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		c = max(1.055 * pow(c, vec3(1. / 2.4)) - .055, vec3(0.));
	}
	float key = max(dot(n, normalize(vec3(-.46, .64, .88))), 0.);
	float strip = pow(max(dot(n, normalize(vec3(-.24, .28, 1.))), 0.), 45.);
	float rim = pow(1.-max(0.,n.z), 3.);
	ALBEDO = c * tint * (.46 + .73*key) + vec3(1.,.87,.66)*.25*strip + vec3(.2,.34,.4)*rim;
}

shader_type spatial;

uniform float daylight;
uniform float dusk;
varying float range_fade;
varying float glass;
varying vec3 world_pos;

void vertex() {
	// glTF COLOR_0 is linear. Compatibility shades in display space.
	vec3 tint = COLOR.rgb;
	glass = 1.-smoothstep(.01,.04,distance(tint,vec3(.055,.22,.319)));
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = max(1.055*pow(tint,vec3(1./2.4))-.055,vec3(0.));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	range_fade = smoothstep(106.,159.,world_pos.z);
}

void fragment() {
	ALBEDO = COLOR.rgb*(1.-range_fade*.98)*(1.-.72*glass);
	ROUGHNESS = mix(.67,.19,glass);
	// Keep the far ridges separated through the sea haze, even in backlight.
	vec3 haze = mix(vec3(.30,.46,.57),vec3(.54,.44,.42),dusk);
	vec3 reflection = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float y = reflection.y + sin(reflection.x*13.)*.035;
	vec3 pane = mix(vec3(.019,.073,.11), vec3(.35,.59,.68), smoothstep(-.44,.17,y));
	pane += vec3(.13,.17,.18)*smoothstep(-.068,.016,y)*(1.-smoothstep(.016,.045,y));
	pane = mix(vec3(.97,.46,.12)*(.66+.28*cos(world_pos.y*17.)),pane,daylight);
	vec3 glow = haze*(.10+.90*daylight)*range_fade + pane*glass;
	EMISSION = OUTPUT_IS_SRGB ? glow : pow(glow,vec3(2.2));
}

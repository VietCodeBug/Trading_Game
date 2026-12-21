shader_type spatial;

// Surface IDs are stored in the first UV by bay_fleet.py. The same material
// serves every body and axle, independent of the underlying paint colour.
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform bool parked = false;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = max(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - .055, vec3(0.0));
	}
}

void fragment() {
	int surface = int(round(UV.x * 10.0));
	vec3 base = COLOR.rgb;
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float edge = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
	float daylight = 1.0 - night;
	float sky = smoothstep(-.08, .38, ray.y);
	float shine = smoothstep(.24,.36,ray.y) - smoothstep(.36,.61,ray.y);
	vec3 tint = mix(vec3(.24,.34,.49),vec3(.73,.89,1.),sky);
	vec3 fill = vec3(0.0);
	ROUGHNESS = .295;
	METALLIC = .12;
	if (surface == 1) {
		// Break the sky reflection with a low roofline, dark tint and a
		// soft diagonal glint. Use view direction so it follows the player.
		float u = atan(ray.z,ray.x)*5.0 + local_pos.x*.35 + local_pos.z*.37;
		float roof = .085 + fract(sin(floor(u)*15.4)*692.5)*.31;
		float slope = ray.y*.44 + local_pos.y*.62 + .18*local_pos.x + .047*local_pos.z;
		float city = smoothstep(roof-.023,roof+.023,slope-.48);
		float band = fract(slope*.87 + .19);
		float strip = smoothstep(.22,.24,band) - smoothstep(.375,.42,band);
		float glint = smoothstep(.9,1.,sin(u*1.92 + ray.y*2.9));
		base = vec3(.057,.086,.124);
		fill = vec3(.43,.62,.84)*(.24+.21*city+.17*edge+.107*glint+.145*strip)*(.25+.75*daylight);
		ROUGHNESS = .18;
		METALLIC = .32;
	} else if (surface == 2) {
		fill = vec3(.96,.94,.83) * (parked ? .07 : .31 + night * 1.04);
	} else if (surface == 3 || surface == 6) {
		fill = (surface==3 ? vec3(1.,.035,.015) : vec3(1.,.47,.045))*(parked ? .08 : .24+.63*night);
	} else if (surface == 4) {
		fill = tint*(.13+.25*sky+.14*shine)*(.22+.78*daylight);
		METALLIC = .73;
		ROUGHNESS = .22;
	} else if (surface == 5) {
		ROUGHNESS = .76;
		METALLIC = .0;
		fill = vec3(.032,.036,.042)*daylight;
	} else {
		float height = smoothstep(.22,1.05,local_pos.y);
		base *= mix(.78,1.,height);
		fill = (tint*(.04+.085*shine+.13*edge)+base*.21)*(.39+.61*daylight);
	}
	ALBEDO = base;
	EMISSION = OUTPUT_IS_SRGB ? fill : pow(fill,vec3(2.2));
}

shader_type spatial;
uniform float daylight = 1.;
varying float window;
varying float occupied;
varying vec3 point;

void vertex() {
	// Two blue vertex tints in bay_terraces.py distinguish lit and dark rooms.
	vec3 tint = COLOR.rgb;
	occupied = 1. - step(.018, distance(tint, vec3(.055,.220,.319)));
	window = max(occupied, 1. - step(.018, distance(tint, vec3(.055,.122,.319))));
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = max(1.055 * pow(tint, vec3(1./2.4)) - .055, vec3(0.));
	}
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, vec3(.044,.064,.086), window);
	ROUGHNESS = mix(.77,.22,window);
	if (window > .5) {
		// Broken skyline and thin sky reflections on the sliding doors.
		vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL),0.)).xyz;
		float angle = atan(ray.z,ray.x);
		float roof = .16 + fract(sin(floor(angle*6.)*13.4)*847.)*.26;
		float sky = smoothstep(roof-.018,roof+.018,ray.y);
		float fresnel = pow(1. - clamp(dot(VIEW,NORMAL),0.,1.), 3.);
		vec3 reflection = mix(vec3(.17,.22,.30), vec3(.43,.56,.66), sky);
		reflection += vec3(.19)*fresnel;
		float blind = smoothstep(.04,.13,fract(point.y*5.2));
		vec3 lamp = mix(vec3(.054,.079,.126),vec3(.99,.66,.36)*(.65+.24*blind),occupied);
		vec3 glow = mix(lamp,reflection,daylight);
		EMISSION = OUTPUT_IS_SRGB ? glow : pow(glow,vec3(2.2));
	}
}

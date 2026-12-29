shader_type spatial;
// Stone slabs, auction court and boardwalk use world metres, independent of mesh UVs.
uniform bool wood;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	if (OUTPUT_IS_SRGB) COLOR.rgb = max(1.055*pow(COLOR.rgb,vec3(1./2.4))-.055,vec3(0.));
}
void fragment() {
	vec2 tile = wood ? vec2(2.3,.19) : vec2(1.9,1.26);
	vec2 g = p/tile;
	g.x += floor(g.y)*.5;
	vec2 edge = (.5-abs(fract(g)-.5))*tile;
	float aa = max(.001,length(fwidth(p))*.47);
	float line = 1.-smoothstep(.003,.012+aa,min(edge.x,edge.y));
	float variation = fract(53.17*fract(dot(floor(g),vec2(.06711,.00584))));
	vec3 grain = texture(aggregate,p*(wood ? vec2(.23,2.4):vec2(.31))).rgb;
	float shade = (wood ? .74 : .79) + (wood ? .22 : .11)*variation;
	ALBEDO = COLOR.rgb*(shade-.31*line/(1.+aa*24.))*(.77+.42*grain);
	ROUGHNESS = (wood ? .51 : .77)+.09*variation;
}

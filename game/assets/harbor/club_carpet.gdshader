shader_type spatial;
varying vec2 floor_pos;
void vertex(){
	floor_pos = VERTEX.xz;
}
void fragment(){
	vec2 p = floor_pos;
	float x = abs(p.x);
	vec2 cell = abs(fract(p * 1.65 + .5) - .5);
	float edge = abs(cell.x+cell.y-.46);
	float aa = max(.003,fwidth(edge));
	float weave = 1.-smoothstep(.008,.014+aa,edge);
	float dot_pattern = 1.-smoothstep(.024,.036+aa,length(cell));
	float runner = 1.-step(1.52,x);
	vec3 color = mix(vec3(.049,.014,.036),vec3(.27,.018,.041),runner);
	color += vec3(.094,.038,.014)*(weave*.47+dot_pattern);
	float border = min(abs(x-1.48),abs(x-1.33));
	color = mix(color, vec3(.66,.31,.078),1.-smoothstep(.009,.015+fwidth(x),border));
	for (int i=0;i<4;i++){
		vec2 center=vec2(i<2 ? -4. : 4.,i%2==0 ? 2.6 : -1.8);
		color *= .38+.62*smoothstep(.48,1.58,length(p-center));
	}
	if (OUTPUT_IS_SRGB) {
		color = max(1.055 * pow(color, vec3(1./2.4)) - .055,vec3(0.));
	}
	ALBEDO = color;
	ROUGHNESS = .96;
}

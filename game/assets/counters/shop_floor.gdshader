shader_type spatial;

uniform sampler2D finish_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.);
uniform vec2 repeat_size;
uniform vec2 room_half_size;
uniform vec4 counter; // Centre XZ and half extents in metres.
varying vec2 floor_pos;

void vertex() {
	floor_pos = VERTEX.xz;
}

void fragment() {
	vec3 base = texture(finish_tex, floor_pos / repeat_size).rgb * tint;
	// The fittings and walls are static. Keep their contact shading in local space.
	vec2 offset = abs(floor_pos - counter.xy) - counter.zw;
	float contact = 1.-smoothstep(.0,.40,length(max(offset,vec2(0.))));
	vec2 wall = room_half_size - abs(floor_pos);
	float edge = 1.-smoothstep(.0,.45,min(wall.x,wall.y));
	float shade = 1. - .38*contact - .22*edge;
	ALBEDO = base * (OUTPUT_IS_SRGB ? shade : pow(shade,2.2));
	ROUGHNESS = .49 + .24 * (1. - base.r);
}

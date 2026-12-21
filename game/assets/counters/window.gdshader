shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

varying vec3 pane;
void vertex() {
	pane = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	// A clear centre, fine highlights near the edges and a cool grazing reflection.
	float f = pow(1. - abs(dot(VIEW,NORMAL)), 3.);
	float diagonal = fract((pane.x + .37*pane.y + .44*pane.z) * .39);
	float streak = smoothstep(.70,.72,diagonal)*(1.-smoothstep(.78,.8,diagonal));
	float horizon = smoothstep(.94,2.05,pane.y);
	ALBEDO = mix(vec3(.14,.33,.35),vec3(.53,.78,.86),horizon);
	ROUGHNESS = .17;
	SPECULAR = .42;
	ALPHA = .105 + .34*f + .067*streak;
}

shader_type sky;

// District A ("Margin Bay") — Late-Afternoon / Golden-Hour Urban Sky Shader
// Godot 4.7 Forward Plus compatible. Syncs sun disc, Mie scattering halo,
// and volumetric-lit cumulus cloud shading to LIGHT0_DIRECTION.

group_uniforms atmosphere;
uniform vec3 zenith_color : source_color = vec3(0.11, 0.30, 0.64);
uniform vec3 mid_sky_color : source_color = vec3(0.31, 0.56, 0.84);
uniform vec3 horizon_color : source_color = vec3(0.98, 0.72, 0.47);
uniform vec3 anti_sun_horizon_color : source_color = vec3(0.75, 0.69, 0.80);
uniform vec3 horizon_mist_color : source_color = vec3(0.92, 0.76, 0.60);
uniform vec3 ground_horizon_color : source_color = vec3(0.68, 0.60, 0.53);
uniform vec3 ground_bottom_color : source_color = vec3(0.19, 0.21, 0.26);
uniform float horizon_mist_height : hint_range(0.02, 0.35) = 0.085;
uniform float exposure_scale : hint_range(0.5, 2.0) = 1.08;

group_uniforms sun;
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.72);
uniform vec3 mie_color : source_color = vec3(1.0, 0.70, 0.40);
uniform float sun_disc_size : hint_range(0.005, 0.08) = 0.020;
uniform float sun_energy : hint_range(0.5, 25.0) = 11.0;
uniform float mie_strength : hint_range(0.0, 2.0) = 0.82;
uniform vec3 fallback_sun_dir = vec3(0.55, 0.26, -0.79);

group_uniforms clouds;
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.91, 0.78);
uniform vec3 cloud_underside_color : source_color = vec3(0.98, 0.68, 0.44);
uniform vec3 cloud_shadow_color : source_color = vec3(0.44, 0.47, 0.65);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.56;
// R optical coverage, G interior scatter, B sun-facing detail. No embedded sun.
uniform sampler2D cumulus : filter_linear_mipmap, repeat_enable;
uniform float cloud_density : hint_range(0.1, 2.5) = 1.10;
uniform float wind_phase = 0.0;
uniform float dusk : hint_range(0.,1.) = 0.0;
uniform float daylight : hint_range(0.,1.) = 1.0;
uniform float cloud_scale : hint_range(0.5, 4.0) = 1.0;

uniform float cirrus_strength : hint_range(0.0, 1.0) = 0.28;

// Smooth 2D value noise and multi-octave FBM
float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm5(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		v += amp * noise2d(p);
		p = rot * p * 2.04 + vec2(13.7, 9.2);
		amp *= 0.50;
	}
	return v;
}

// Two independently advected shells. Sample the lightward neighbour for a
// soft optical rim. Elevation compression makes the farther bank sit lower.
vec3 billows(vec3 sky, vec2 uv, vec2 towards_light, float sunward, float depth,
		float elev, float wet) {
	vec2 p = vec2(uv.x,clamp(uv.y, .006, .992));
	vec3 cloud = textureLod(cumulus,p,depth).rgb;
	float rim = max(0., cloud.r - textureLod(cumulus,p+towards_light,depth+1.).r);
	float scatter = clamp(cloud.g*.82 + cloud.b*.16 + .04, 0.,1.);
	vec3 base = mix(cloud_shadow_color, cloud_underside_color, .42*dusk);
	vec3 highlight = mix(cloud_lit_color, cloud_underside_color, .8*dusk);
	vec3 body = mix(base, highlight, scatter);
	body += highlight*(rim*.47+cloud.b*.17)*(.52+1.3*sunward);
	body *= (1.-wet*.56);
	body += vec3(.012,.019,.037)*(1.-daylight);
	float a = clamp(cloud.r*cloud_density,0.,1.)*smoothstep(.028,.14,elev);
	a *= 1.-smoothstep(.92,.997,elev);
	return mix(sky, body, a*(1.-depth*.19));
}

float henyey_greenstein(float cos_theta, float g) {
	float g2 = g * g;
	float denom = pow(max(1.0 + g2 - 2.0 * g * cos_theta, 0.001), 1.5);
	return (1.0 - g2) / (4.0 * PI * denom);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(fallback_sun_dir);
	float wet = smoothstep(.50,.99,cloud_coverage);
	float sun_dot = dot(dir, sun_dir);
	float sun_dot_clamped = max(sun_dot, 0.0);

	// 1. Atmospheric gradient: rich cobalt-cerulean zenith -> sunlit apricot/gold horizon
	float elev = clamp(dir.y, 0.0, 1.0);
	float sun_az_factor = smoothstep(-0.65, 0.85, sun_dot);
	vec3 local_horizon = mix(anti_sun_horizon_color, horizon_color, sun_az_factor);

	float mid_curve = smoothstep(0.0, 0.32, elev);
	float high_curve = smoothstep(0.16, 0.78, elev);

	vec3 sky_col = mix(mid_sky_color, zenith_color, high_curve);
	sky_col = mix(local_horizon, sky_col, mid_curve);
	// Warm golden-hour glow band hugging the sunward horizon
	float horizon_warmth = pow(1.0 - elev, 4.8) * (0.45 + 0.55 * sun_az_factor);
	sky_col += horizon_color * horizon_warmth * 0.10;

	// 2. Soft Mie scattering halo + crisp sun disc synced to LIGHT0_DIRECTION
	float mie_wide = pow(sun_dot_clamped, 5.0) * 0.38;
	float mie_tight = pow(sun_dot_clamped, 36.0) * 0.85;
	float mie_phase = clamp(henyey_greenstein(sun_dot, 0.72) * 0.14, 0.0, 1.6);
	float above_horizon = smoothstep(-0.04, 0.06, dir.y);
	vec3 mie_glow = mie_color * (mie_wide + mie_tight + mie_phase) * mie_strength * above_horizon;
	sky_col += mie_glow * (1.-.9*wet) * (.015+.45*daylight);

	float sun_angle = acos(clamp(sun_dot, -1.0, 1.0));
	float sun_disc = 1.0 - smoothstep(sun_disc_size * 0.65, sun_disc_size * 1.15, sun_angle);
	float sun_corona = exp(-sun_angle / max(sun_disc_size * 2.8, 0.01)) * 0.75;
	float disc_energy = AT_CUBEMAP_PASS ? min(sun_energy, 3.2) : sun_energy;
	vec3 light_tint = LIGHT0_ENABLED ? mix(sun_color, LIGHT0_COLOR, 0.35) : sun_color;
	sky_col += light_tint * (sun_disc * disc_energy + sun_corona * .74) * above_horizon * (1.-wet) * daylight;

	// 3. Wind is supplied by the world, so pausing the simulation freezes all
	// three cloud layers and reflections together. Seamless over a full turn.
	if (dir.y > .001) {
		float longitude = atan(dir.x, dir.z+.000001)/TAU;
		float v = 1.-asin(clamp(elev,0.,1.))*2./PI;
		// Scatter faint stars behind the banks. Projection has no meridian seam.
		if (daylight < .98 && !AT_CUBEMAP_PASS) {
			vec2 tile = dir.xz/(elev+1.)*206.;
			float magnitude = hash21(floor(tile));
			float star = 1.-smoothstep(.015,.195,length(fract(tile)-.5));
			float night = (1.-daylight)*(1.-wet)*smoothstep(.07,.32,elev);
			sky_col += night*(vec3(.008,.013,.028)+vec3(.66,.75,1.)*star*smoothstep(.986,1.,magnitude));
		}
		vec2 wind = vec2(cos(wind_phase*TAU),sin(wind_phase*TAU));
		vec2 uv = dir.xz*cloud_scale/(elev+.13);
		float wisps = fbm5(uv*vec2(1.53,4.76)+wind*4.+vec2(1.4,7.3));
		float gauze = smoothstep(.38,.73,wisps)*cirrus_strength;
		sky_col = mix(sky_col,cloud_lit_color,gauze*.51);
		float lightward = pow(sun_dot_clamped,5.);
		float tangent = dot(vec2(dir.z,-dir.x), sun_dir.xz);
		vec2 step_uv = vec2(.006*tangent, -.014*clamp(sun_dir.y+.26,.24,1.));
		float eddy = .008*(noise2d(uv*3.7+wind*6.)-.5);
		vec2 high = vec2(longitude+.186+wind_phase*2.,v*.73+.207+eddy);
		vec2 low = vec2(longitude+.846+wind_phase*5.,v*.956-.003+eddy*1.44);
		sky_col = billows(sky_col,high,step_uv,lightward,1.2,elev,wet);
		sky_col = billows(sky_col,low,step_uv,lightward,0.,elev,wet);
		if(wet>.001){
			float bank=fbm5(uv*1.09+wind*8.);
			vec3 storm=mix(cloud_shadow_color*.45,cloud_lit_color*.81,smoothstep(.26,.79,bank));
			sky_col=mix(sky_col,storm,wet*smoothstep(.02,.21,elev)*.85);
		}
	}

	// 4. Subtle urban horizon mist band so distant skyline silhouettes blend naturally
	float mist_band = exp(-abs(dir.y) / max(horizon_mist_height, 0.01));
	vec3 urban_mist = mix(horizon_mist_color, local_horizon, 0.5);
	sky_col = mix(sky_col, urban_mist, mist_band * 0.38 * above_horizon);

	// 5. Lower hemisphere (below horizon) for clean urban reflections & IBL bounce
	float ground_blend = 1. - smoothstep(-.025,.02,dir.y);
	float ground_depth = 1. - smoothstep(-.58,0.,dir.y);
	vec3 ground_col = mix(ground_horizon_color, ground_bottom_color, ground_depth);
	// Warm bounce near sun azimuth on ground horizon
	ground_col += horizon_color * pow(sun_dot_clamped, 3.0) * (1.0 - ground_depth) * 0.18;

	vec3 final_col = mix(sky_col, ground_col*(.06+.94*daylight), ground_blend) * exposure_scale;
	COLOR = max(final_col, vec3(0.0));
}

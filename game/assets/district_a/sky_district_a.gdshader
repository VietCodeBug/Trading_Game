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
uniform float cloud_density : hint_range(0.1, 2.5) = 1.32;
uniform float cloud_scale : hint_range(0.5, 4.0) = 1.38;
uniform float cloud_speed : hint_range(0.0, 0.08) = 0.0075;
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

float cumulus_field(vec2 uv, float t) {
	vec2 wind = vec2(t * 0.85, t * 0.32);
	// Gentle domain warp for billowy cumulus silhouettes
	vec2 warp = vec2(
		fbm5(uv * 0.65 + wind * 0.6 + vec2(3.1, 7.4)),
		fbm5(uv * 0.65 + wind * 0.6 + vec2(11.8, 2.9))
	);
	float base = fbm5(uv + wind + (warp - 0.5) * 0.85);
	float detail = noise2d(uv * 3.6 + wind * 1.45);
	float shape = mix(base, base * (0.78 + 0.42 * detail), 0.55);
	float thresh = mix(0.68, 0.30, cloud_coverage);
	return smoothstep(thresh, thresh + 0.34, shape);
}

float henyey_greenstein(float cos_theta, float g) {
	float g2 = g * g;
	float denom = pow(max(1.0 + g2 - 2.0 * g * cos_theta, 0.001), 1.5);
	return (1.0 - g2) / (4.0 * PI * denom);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(fallback_sun_dir);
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
	sky_col += horizon_color * horizon_warmth * 0.24;

	// 2. Soft Mie scattering halo + crisp sun disc synced to LIGHT0_DIRECTION
	float mie_wide = pow(sun_dot_clamped, 5.0) * 0.38;
	float mie_tight = pow(sun_dot_clamped, 36.0) * 0.85;
	float mie_phase = clamp(henyey_greenstein(sun_dot, 0.72) * 0.14, 0.0, 1.6);
	float above_horizon = smoothstep(-0.04, 0.06, dir.y);
	vec3 mie_glow = mie_color * (mie_wide + mie_tight + mie_phase) * mie_strength * above_horizon;
	sky_col += mie_glow;

	float sun_angle = acos(clamp(sun_dot, -1.0, 1.0));
	float sun_disc = 1.0 - smoothstep(sun_disc_size * 0.65, sun_disc_size * 1.15, sun_angle);
	float sun_corona = exp(-sun_angle / max(sun_disc_size * 2.8, 0.01)) * 0.75;
	float disc_energy = AT_CUBEMAP_PASS ? min(sun_energy, 3.2) : sun_energy;
	vec3 light_tint = LIGHT0_ENABLED ? mix(sun_color, LIGHT0_COLOR, 0.35) : sun_color;
	sky_col += light_tint * (sun_disc * disc_energy + sun_corona * 1.6) * above_horizon;

	// 3. Procedural volumetric-lit cumulus + soft high cirrus clouds on curved sky shell
	if (dir.y > 0.008) {
		float t = TIME * cloud_speed;
		// Curved planetary dome projection prevents harsh horizon stretching
		float R = 68.0;
		float H = 2.6;
		float dist = -R * dir.y + sqrt(R * R * dir.y * dir.y + 2.0 * R * H + H * H);
		vec2 cloud_uv = (dir.xz * dist) * 0.065 * cloud_scale;

		// Subtle high-altitude wispy cirrus layer
		vec2 cirrus_uv = cloud_uv * 0.55 + vec2(t * 0.45, -t * 0.18);
		float cirrus_n = fbm5(cirrus_uv * vec2(1.9, 0.75) + vec2(4.2, 8.1));
		float cirrus = smoothstep(0.56, 0.84, cirrus_n) * cirrus_strength;
		float cirrus_fade = smoothstep(0.02, 0.24, dir.y) * smoothstep(0.95, 0.30, dir.y);
		vec3 cirrus_col = mix(cloud_lit_color, sun_color, 0.35 + 0.35 * sun_dot_clamped);
		sky_col = mix(sky_col, cirrus_col, cirrus * cirrus_fade * 0.55);

		// Main cumulus deck with directional self-shadowing toward LIGHT0_DIRECTION
		float d0 = cumulus_field(cloud_uv, t);
		if (d0 > 0.002) {
			vec2 sun_step = normalize(sun_dir.xz + vec2(0.0001)) * 0.24;
			float d_sun1 = cumulus_field(cloud_uv + sun_step * 0.55, t);
			float d_sun2 = cumulus_field(cloud_uv + sun_step * 1.35, t);
			float occlusion = clamp((d_sun1 * 0.65 + d_sun2 * 0.35) * 1.35, 0.0, 1.0);
			float direct_lit = clamp(1.0 - occlusion * 0.82, 0.08, 1.0);

			// Silver lining forward scattering + warm golden-hour underside bounce
			float silver = pow(sun_dot_clamped, 6.0) * (1.0 - d0 * 0.55) * 0.95;
			float edge_glow = (1.0 - d0) * pow(sun_dot_clamped, 3.0) * 0.55;
			float low_angle = 1.0 - smoothstep(0.05, 0.48, dir.y);

			vec3 lit_tint = mix(cloud_lit_color, cloud_underside_color, low_angle * 0.62 + 0.18);
			vec3 cloud_col = mix(cloud_shadow_color, lit_tint, direct_lit);
			cloud_col += sun_color * (silver + edge_glow) * 0.65;
			// Soft atmospheric aerial perspective blending distant clouds into horizon haze
			float aerial = exp(-dist * 0.042);
			cloud_col = mix(local_horizon * 1.02, cloud_col, clamp(aerial, 0.18, 1.0));

			float horizon_fade = smoothstep(0.012, 0.18, dir.y);
			float alpha = clamp(d0 * cloud_density * horizon_fade, 0.0, 0.96);
			sky_col = mix(sky_col, cloud_col, alpha);
		}
	}

	// 4. Subtle urban horizon mist band so distant skyline silhouettes blend naturally
	float mist_band = exp(-abs(dir.y) / max(horizon_mist_height, 0.01));
	vec3 urban_mist = mix(horizon_mist_color, local_horizon, 0.5);
	sky_col = mix(sky_col, urban_mist, mist_band * 0.38 * above_horizon);

	// 5. Lower hemisphere (below horizon) for clean urban reflections & IBL bounce
	float ground_blend = smoothstep(0.02, -0.025, dir.y);
	float ground_depth = smoothstep(0.0, -0.58, dir.y);
	vec3 ground_col = mix(ground_horizon_color, ground_bottom_color, ground_depth);
	// Warm bounce near sun azimuth on ground horizon
	ground_col += horizon_color * pow(sun_dot_clamped, 3.0) * (1.0 - ground_depth) * 0.18;

	vec3 final_col = mix(sky_col, ground_col, ground_blend) * exposure_scale;
	COLOR = max(final_col, vec3(0.0));
}

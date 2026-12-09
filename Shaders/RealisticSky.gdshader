
shader_type sky;
render_mode use_half_res_pass;

group_uniforms SkyColors;
uniform vec3 day_top_color : source_color = vec3(0.14, 0.42, 0.82);
uniform vec3 day_horizon_color : source_color = vec3(0.62, 0.78, 0.94);
uniform vec3 sunset_horizon_color : source_color = vec3(0.95, 0.44, 0.16);
uniform vec3 sunset_top_color : source_color = vec3(0.18, 0.20, 0.42);
uniform vec3 night_top_color : source_color = vec3(0.06, 0.090, 0.025);
uniform vec3 night_horizon_color : source_color = vec3(0.016, 0.027, 0.85);

group_uniforms SunAndMoon;
uniform float sun_size : hint_range(0.005, 0.1) = 0.025;
uniform float sun_halo : hint_range(1.0, 20.0) = 6.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 moon_direction = vec3(0.0, 0.5, -0.866);
uniform float moon_size : hint_range(0.005, 0.1) = 0.028;
uniform vec3 moon_color : source_color = vec3(0.86, 0.91, 1.0);

group_uniforms Clouds;
uniform float cloud_speed : hint_range(0.0, 0.2) = 0.05;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.65;
uniform float cloud_density : hint_range(0.0, 2.0) = 0.5;
uniform float cloud_scale : hint_range(0.5, 6.0) = 1.8;

group_uniforms Stars;
uniform float star_intensity : hint_range(0.0, 3.0) = 1.8;
uniform float star_scale : hint_range(40.0, 300.0) = 140.0;
uniform float star_size : hint_range(0.04, 0.25) = 0.16;
uniform float twinkle_speed : hint_range(0.0, 5.0) = 2.5;
uniform float twinkle_strength : hint_range(0.0, 1.0) = 0.65;

group_uniforms Atmosphere;
uniform float horizon_fog_strength : hint_range(0.0, 1.0) = 0.18;
uniform float horizon_fog_height : hint_range(0.0, 0.5) = 0.16;
uniform vec3 day_haze_color : source_color = vec3(0.72, 0.82, 0.92);
uniform vec3 night_haze_color : source_color = vec3(0.10, 0.13, 0.22);

group_uniforms CycleState;
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float sunset_factor : hint_range(0.0, 1.0) = 0.0;


float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

	return mix(
		mix(a, b, u.x),
		mix(c, d, u.x),
		u.y
	);
}


float fbm_clouds(vec2 p) {
	float v = 0.0;
	float a = 0.5;

	mat2 rot = mat2(
		vec2(0.8, 0.6),
		vec2(-0.6, 0.8)
	);

	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = rot * p * 2.05;
		a *= 0.5;
	}

	return v;
}


vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}


float star_layer(vec3 dir, float scale, float time_offset) {
	vec3 p = dir * scale;
	vec3 id = floor(p);
	vec3 f = fract(p) - 0.5;
	vec3 rnd = hash33(id);

	if (rnd.x < 0.94) {
		return 0.0;
	}

	vec3 offset = (rnd - 0.5) * 0.55;

	float d = length(f - offset);
	float size = star_size * mix(0.55, 1.0, rnd.y);

	float star = 1.0 - smoothstep(
		0.0,
		size,
		d
	);

	float twinkle = 1.0 - twinkle_strength * 0.5
		+ twinkle_strength * 0.5 * sin(
			TIME * twinkle_speed +
			rnd.z * 62.83 +
			time_offset
		);

	return star * star * twinkle * (0.5 + rnd.y * 0.5);
}


void sky() {
	vec3 dir = normalize(EYEDIR);

	float horizon = clamp(dir.y, 0.0, 1.0);
	float horizon_curve = pow(1.0 - horizon, 3.2);

	vec3 sun_dir = LIGHT0_ENABLED
		? normalize(LIGHT0_DIRECTION)
		: normalize(vec3(0.3, 0.6, -0.7));

	vec3 moon_dir = normalize(moon_direction);

	vec3 top_col = mix(
		day_top_color,
		sunset_top_color,
		sunset_factor
	);

	top_col = mix(
		top_col,
		night_top_color,
		night_factor
	);

	vec3 hor_col = mix(
		day_horizon_color,
		sunset_horizon_color,
		sunset_factor
	);

	hor_col = mix(
		hor_col,
		night_horizon_color,
		night_factor
	);

	vec3 sky_col = mix(
		top_col,
		hor_col,
		horizon_curve
	);


	// SUN GLOW

	float sun_dot = max(dot(dir, sun_dir), 0.0);

	float sun_glow = pow(sun_dot, 5.0)
		* (0.25 + 0.75 * sunset_factor)
		* (1.0 - night_factor);

	sky_col += sunset_horizon_color * sun_glow * 0.65;


	// SUN DISC

	if (sun_dir.y > -0.15) {
		float sun_ang = acos(
			clamp(dot(dir, sun_dir), -1.0, 1.0)
		);

		float disc = 1.0 - smoothstep(
			sun_size * 0.65,
			sun_size,
			sun_ang
		);

		float corona = exp(
			-sun_ang * sun_halo * 12.0
		) * 0.6;

		float sun_vis = smoothstep(
			-0.12,
			0.08,
			sun_dir.y
		);

		vec3 active_sun_col = mix(
			sun_color,
			vec3(1.0, 0.55, 0.25),
			sunset_factor
		);

		sky_col += active_sun_col
			* (disc * 4.5 + corona)
			* sun_vis;
	}


	// STARS

	float star_mask = smoothstep(
		0.02,
		0.25,
		dir.y
	) * night_factor;

	if (star_mask > 0.01 && star_intensity > 0.0) {
		float stars = star_layer(
			dir,
			star_scale,
			0.0
		);

		stars += star_layer(
			dir,
			star_scale * 0.65,
			1.7
		) * 0.8;

		sky_col += vec3(0.88, 0.93, 1.0)
			* stars
			* star_intensity
			* star_mask;
	}


	// MOON

	if (moon_dir.y > -0.15 && night_factor > 0.02) {
		float moon_ang = acos(
			clamp(dot(dir, moon_dir), -1.0, 1.0)
		);

		float moon_disc = 1.0 - smoothstep(
			moon_size * 0.85,
			moon_size,
			moon_ang
		);

		float moon_halo = exp(
			-moon_ang * 28.0
		) * 0.35;

		float moon_vis = smoothstep(
			-0.1,
			0.08,
			moon_dir.y
		) * smoothstep(
			0.05,
			0.45,
			night_factor
		);

		vec2 moon_uv = vec2(
			dot(dir - moon_dir, vec3(1.0, 0.0, 0.0)),
			dot(dir - moon_dir, vec3(0.0, 1.0, 0.0))
		) / moon_size;

		float craters = 0.82 + 0.18 * noise2d(
			moon_uv * 4.5
		);

		sky_col += moon_color
			* (moon_disc * 2.2 * craters + moon_halo)
			* moon_vis;
	}


	// PROCEDURAL CLOUDS

	if (dir.y > 0.01 && cloud_density > 0.01) {
		vec2 cloud_uv = (
			dir.xz / (dir.y + 0.16)
		) * cloud_scale;

		cloud_uv += vec2(
			TIME * cloud_speed,
			TIME * cloud_speed * 0.35
		);

		float n = fbm_clouds(cloud_uv);
		float threshold = 1.0 - cloud_coverage;

		float cloud_alpha = smoothstep(
			threshold,
			threshold + 0.28,
			n
		);

		cloud_alpha *= smoothstep(
			0.01,
			0.18,
			dir.y
		);

		cloud_alpha *= clamp(
			cloud_density,
			0.0,
			1.0
		);

		vec3 day_cloud_lit = mix(
			vec3(0.98, 0.98, 1.0),
			vec3(1.0, 0.68, 0.45),
			sunset_factor
		);

		vec3 day_cloud_shadow = mix(
			vec3(0.55, 0.62, 0.72),
			vec3(0.45, 0.32, 0.38),
			sunset_factor
		);

		vec3 night_cloud = vec3(0.06, 0.08, 0.14);

		float light_scatter = pow(
			max(dot(dir, sun_dir), 0.0),
			4.0
		) * (1.0 - night_factor);

		float moon_scatter = pow(
			max(dot(dir, moon_dir), 0.0),
			6.0
		) * night_factor;

		vec3 cloud_col = mix(
			day_cloud_shadow,
			day_cloud_lit,
			smoothstep(
				threshold,
				threshold + 0.45,
				n
			)
		);

		cloud_col += vec3(1.0, 0.75, 0.45)
			* light_scatter
			* 0.45;

		cloud_col = mix(
			cloud_col,
			night_cloud + moon_color * moon_scatter * 0.35,
			night_factor
		);

		sky_col = mix(
			sky_col,
			cloud_col,
			cloud_alpha
		);
	}


	// ATMOSPHERIC HAZE

	vec3 haze_color = mix(
		day_haze_color,
		night_haze_color,
		night_factor
	);

	haze_color = mix(
		haze_color,
		sunset_horizon_color,
		sunset_factor * 0.45
	);

	float haze_mask = 1.0 - smoothstep(
		0.0,
		horizon_fog_height,
		abs(dir.y)
	);

	float haze_amount = haze_mask
		* horizon_fog_strength;

	sky_col = mix(
		sky_col,
		haze_color,
		haze_amount
	);


	// GROUND HEMISPHERE

	if (dir.y < 0.0) {
		vec3 ground_col = hor_col * 0.45;

		sky_col = mix(
			hor_col,
			ground_col,
			1.0 - smoothstep(
				-0.25,
				0.0,
				dir.y
			)
		);
	}

	COLOR = sky_col;
}

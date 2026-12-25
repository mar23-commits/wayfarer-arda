// Sky: a scattering-style gradient by sun height, sun and moon discs, stars, and drifting clouds.
shader_type sky;
render_mode use_half_res_pass;

uniform vec3 sun_dir = vec3(0.0, 0.5, -0.8);
uniform vec3 moon_dir = vec3(0.0, -0.5, 0.8);
uniform float moon_phase = 0.5;          // 0 new, 0.5 full, 1 new
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform float cloud_cover = 0.45;
uniform float cloud_speed = 0.004;
uniform float grey = 0.0;                // an overcast sky: one lid of cloud, no blue, no sun or stars
uniform float mist = 0.0;                // and mist hiding it, thickest low down
uniform float exposure = 1.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec3 sky_colour(vec3 dir, vec3 sd) {
	float sun_h = sd.y;
	float day = smoothstep(-0.12, 0.25, sun_h);
	float dusk = smoothstep(-0.15, 0.05, sun_h) * (1.0 - smoothstep(0.05, 0.35, sun_h));
	vec3 zen_day = vec3(0.20, 0.42, 0.85);
	vec3 hor_day = vec3(0.68, 0.80, 0.95);
	vec3 zen_night = vec3(0.004, 0.008, 0.022);
	vec3 hor_night = vec3(0.015, 0.025, 0.05);
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 zen = mix(zen_night, zen_day, day);
	vec3 hor = mix(hor_night, hor_day, day);
	vec3 c = mix(hor, zen, pow(up, 0.45));
	// Dawn and dusk glow toward the sun.
	float toward = pow(max(dot(dir.xz, sd.xz) / max(length(dir.xz) * length(sd.xz), 0.0001), 0.0), 3.0);
	c += vec3(1.0, 0.42, 0.15) * dusk * toward * (1.0 - up) * 1.4;
	// Glow round the sun.
	float mu = max(dot(dir, sd), 0.0);
	c += vec3(1.0, 0.85, 0.6) * pow(mu, 12.0) * 0.5 * day;
	// Below the horizon fades to the ground's haze.
	if (dir.y < 0.0) {
		c = mix(hor, hor * 0.6, clamp(-dir.y * 3.0, 0.0, 1.0));
	}
	return c;
}

void sky() {
	vec3 dir = EYEDIR;
	vec3 sd = normalize(sun_dir);
	vec3 c = sky_colour(dir, sd);
	float night = 1.0 - smoothstep(-0.18, 0.02, sd.y);
	if (!AT_HALF_RES_PASS || true) {
		// Stars.
		if (dir.y > 0.0) {
			vec3 cell = floor(dir * 320.0);
			float s = hash(cell);
			float star = step(0.9965, s) * (0.5 + 0.5 * sin(TIME * (2.0 + s * 5.0) + s * 40.0));
			c += vec3(star) * night * smoothstep(0.0, 0.2, dir.y) * 0.9;
		}
		// Sun disc.
		float sun = smoothstep(0.9994, 0.9997, dot(dir, sd));
		c += vec3(30.0, 26.0, 20.0) * sun * smoothstep(-0.03, 0.02, sd.y) * (1.0 - mist);
		// Moon disc, lit by its phase.
		vec3 md = normalize(moon_dir);
		float mdot = dot(dir, md);
		if (mdot > 0.9990) {
			float lit = 1.0 - abs(moon_phase - 0.5) * 2.0;
			c += vec3(0.9, 0.92, 1.0) * (0.3 + 1.6 * lit) * smoothstep(0.9990, 0.9993, mdot);
		}
		c += vec3(0.25, 0.28, 0.35) * pow(max(mdot, 0.0), 200.0) * 0.4 * night;
	}
	// Clouds on a dome.
	if (dir.y > 0.0) {
		vec2 uv = dir.xz / (dir.y + 0.12) * 0.35;
		uv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float n = texture(cloud_noise, uv).r * 0.65 + texture(cloud_noise, uv * 2.7 + 0.3).r * 0.35;
		float cov = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.28, n);
		float day = smoothstep(-0.12, 0.25, sd.y);
		vec3 lit = mix(vec3(0.03, 0.035, 0.05), vec3(1.0, 0.98, 0.95), day);
		float dusk = smoothstep(-0.15, 0.05, sd.y) * (1.0 - smoothstep(0.05, 0.35, sd.y));
		lit = mix(lit, vec3(1.0, 0.55, 0.35), dusk * 0.7);
		vec3 shade = lit * mix(0.55, 1.0, smoothstep(0.3, 0.9, n));
		float fade = smoothstep(0.0, 0.15, dir.y);
		c = mix(c, shade, cov * fade * 0.92);
	}
	if (grey > 0.0 || mist > 0.0) {
		float day = smoothstep(-0.12, 0.25, sd.y);
		vec3 lid = mix(vec3(0.012, 0.014, 0.02), vec3(1.02, 1.07, 1.13), day);
		float up = clamp(dir.y, 0.0, 1.0);
		vec2 uv = dir.xz / (up + 0.25) * 0.5 + vec2(TIME * cloud_speed * 1.6, 0.0);
		float n = texture(cloud_noise, uv).r * 0.6 + texture(cloud_noise, uv * 2.3 + 0.4).r * 0.4;
		vec3 low = lid * mix(1.12, mix(0.62, 1.05, smoothstep(0.25, 0.75, n)), smoothstep(0.02, 0.3, up));
		low += lid * 0.35 * pow(max(dot(dir, sd), 0.0), 6.0) * day;      // brighter where the sun is behind it
		c = mix(c, low, clamp(grey * 1.05, 0.0, 1.0));
		c = mix(c, lid * 1.08, mist * mix(1.0, 0.75, up));
	}
	COLOR = c * exposure;
}

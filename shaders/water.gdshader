// Every river, pool and sea (world/water_look.gd): procedural ripples as normal maps, Fresnel
// reflections of the sky and (when asked for) of what is on the screen, light that is bent and
// swallowed on its way to the bed, caustics on the shallows, and foam where it meets the shore.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, shadows_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec3 deep : source_color = vec3(0.10, 0.14, 0.12);     // the colour of deep water
uniform vec3 swallow = vec3(1.1, 0.62, 0.75);                  // how fast each colour is lost, for each metre
uniform vec2 flow = vec2(0.0, 0.25);                           // metres a second
uniform float choppy = 0.35;                                   // how steep its ripples are
uniform float ripple_size = 0.22;                              // ripples: repeats for each metre
uniform float foam = 0.5;
uniform int march = 0;                                         // steps of screen-space reflection, 0 for none
uniform float caustics = 1.0;                                  // 0 turns them off
uniform float sun = 1.0;                                       // how much sun gets through now (world/sky_rig.gd)
uniform float rain = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 seen_at(vec2 uv, mat4 inv) {
	vec4 p = inv * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0);
	return p.xyz / p.w;
}

// Bright lines where ripples gather the sun on the bed.
float caustic(vec2 p, float t) {
	vec2 i = p;
	float c = 1.0;
	for (int n = 1; n <= 3; n++) {
		float s = t * (1.0 - 1.4 / float(n));
		i = p + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
		c += 1.0 / max(length(vec2(p.x / (sin(i.x + s) * 200.0 + 0.0001), p.y / (cos(i.y + s) * 200.0 + 0.0001))), 0.0001);
	}
	c = clamp(1.17 - pow(max(c / 3.0, 0.0001), 1.4) * 0.005, 0.0, 1.0);
	return pow(max(abs(c), 0.0), 8.0);
}

void fragment() {
	vec2 p = wpos.xz;
	float dist = length(VERTEX);
	// Two sets of ripples crossing, and broad slow ones under them, all carried along by the flow.
	vec2 drift = flow * TIME;
	vec3 a = texture(ripples, (p - drift) * ripple_size).rgb * 2.0 - 1.0;
	vec3 b = texture(ripples, (p.yx * vec2(1.0, -1.0) - drift * 0.6 + vec2(TIME * 0.06, 0.0)) * ripple_size * 0.43).rgb * 2.0 - 1.0;
	vec3 c = texture(ripples, (p - drift * 0.8) * ripple_size * 0.09).rgb * 2.0 - 1.0;
	vec2 slope = (a.xy * 0.5 + b.xy * 0.7 + c.xy * 0.5) * choppy;
	if (rain > 0.0) {   // drops prick it all over
		vec3 d = texture(ripples, p * 1.9 + vec2(TIME * 1.7, -TIME * 1.3)).rgb * 2.0 - 1.0;
		slope += d.xy * rain * 0.5 * (1.0 - smoothstep(10.0, 45.0, dist));
	}
	// Far off the ripples are smaller than a dot: what is lost from the slope makes the shine broader.
	float far = smoothstep(20.0, 260.0, dist);
	slope *= mix(1.0, 0.3, far);
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// What lies under it, bent by the ripples; nothing that stands before the water may be drawn into it.
	float straight = max(VERTEX.z - seen_at(SCREEN_UV, INV_PROJECTION_MATRIX).z, 0.0);
	vec2 bent = SCREEN_UV + slope * 0.16 * clamp(straight, 0.0, 1.0) / max(dist * 0.25, 1.0);
	vec3 bed = seen_at(bent, INV_PROJECTION_MATRIX);
	if (bed.z > VERTEX.z) {
		bent = SCREEN_UV;
		bed = seen_at(bent, INV_PROJECTION_MATRIX);
	}
	float through = max(length(bed) - dist, 0.0);              // metres of water the eye looks through
	vec3 bed_world = (INV_VIEW_MATRIX * vec4(bed, 1.0)).xyz;
	float depth = max(wpos.y - bed_world.y, 0.0);
	vec3 clear = exp(-swallow * min(through + depth * 0.6, 60.0));
	vec3 under = textureLod(screen_tex, bent, 0.0).rgb;
	if (caustics > 0.0 && depth > 0.02 && depth < 4.0 && dist < 60.0) {
		float web = caustic(bed_world.xz * 2.2 - drift * 0.6, TIME * 0.9 + 20.0);
		under *= 1.0 + (web * 1.3 - 0.22) * caustics * sun * smoothstep(0.02, 0.25, depth) * (1.0 - smoothstep(1.2, 4.0, depth)) * (1.0 - smoothstep(35.0, 60.0, dist));
	}

	float facing = clamp(abs(dot(vn, VIEW)), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(clamp(1.0 - facing, 0.0, 1.0), 5.0);

	// Foam: a ragged, moving edge along the shore and round whatever stands in the water.
	// Quick water has flecks of it in midstream too.
	float froth = texture(foam_noise, (p - drift) * 0.21).r * texture(foam_noise, (p.yx - drift.yx * 0.7) * 0.47 + TIME * 0.02).r;
	froth = smoothstep(0.30, 0.62, froth + c.x * 0.08);
	float edge = 1.0 - smoothstep(0.0, 0.16, depth);
	float white = foam * froth * max(edge * 0.75, 0.3 * smoothstep(0.7, 1.0, foam)) * (1.0 - smoothstep(50.0, 150.0, dist));

	ALBEDO = mix(deep * (1.0 - clear), vec3(0.72, 0.75, 0.74), white);
	EMISSION = under * clear * (1.0 - fresnel) * (1.0 - white);
	NORMAL = FRONT_FACING ? vn : -vn;
	ROUGHNESS = mix(mix(0.045, 0.16, far) + rain * 0.08, 0.8, white);
	SPECULAR = 0.25;                                            // water mirrors 2% of what is straight above it
	ALPHA = smoothstep(0.0, 0.06, through);                     // no hard line at the shore

	// Screen-space reflection: the mirrored ray is followed over what is already drawn.
	if (march > 0 && FRONT_FACING) {
		vec3 calm = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x * 0.45, 1.0, slope.y * 0.45)), 0.0)).xyz);
		vec3 ray = reflect(-VIEW, calm);
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float grow = march > 20 ? 1.2 : 1.36;
		float t = 0.25 * (0.85 + 0.3 * grain);
		float before = 0.0;
		vec2 hit = vec2(-1.0);
		for (int i = 0; i < march; i++) {
			vec3 q = VERTEX + ray * t;
			vec4 s = PROJECTION_MATRIX * vec4(q, 1.0);
			if (s.w <= 0.0) {
				break;
			}
			vec2 uv = s.xy / s.w * 0.5 + 0.5;
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
				break;
			}
			float gap = seen_at(uv, INV_PROJECTION_MATRIX).z - q.z;
			if (gap > 0.0) {
				if (gap < (t - before) * 1.6 + 0.4) {
					float lo = before;
					float hi = t;
					for (int k = 0; k < 4; k++) {
						float mid = (lo + hi) * 0.5;
						vec3 m = VERTEX + ray * mid;
						vec4 ms = PROJECTION_MATRIX * vec4(m, 1.0);
						uv = ms.xy / ms.w * 0.5 + 0.5;
						if (seen_at(uv, INV_PROJECTION_MATRIX).z > m.z) {
							hi = mid;
						} else {
							lo = mid;
						}
					}
					hit = uv;
					break;
				}
			}
			before = t;
			t *= grow;
		}
		if (hit.x >= 0.0) {
			vec2 e = smoothstep(vec2(0.0), vec2(0.1), hit) * (1.0 - smoothstep(vec2(0.9), vec2(1.0), hit));
			RADIANCE = vec4(textureLod(screen_tex, hit, 1.0).rgb, e.x * e.y);
		}
	}
}

// Terrain: realistic ground layers blended by slope, the ground mask (Road, town, woodland)
// and broad noise, with two texture scales to hide tiling.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_mask : filter_linear, repeat_disable;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform vec2 world_min = vec2(-2048.0);
uniform vec2 world_extent = vec2(4096.0);
uniform float tile_near = 0.25;   // repeats per metre, near
uniform float tile_far = 0.045;   // repeats per metre, far
uniform vec3 grass_tint : source_color = vec3(0.70, 0.86, 0.52);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 two_scale(sampler2D t, vec2 p, float far_w) {
	vec4 a = texture(t, p * tile_near);
	vec4 b = texture(t, p * tile_far);
	return mix(a, b, far_w);
}

// Rock on steep faces is projected from the sides so it does not stretch.
vec4 tri(sampler2D t, vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy * scale) * w.x + texture(t, p.xz * scale) * w.y + texture(t, p.xy * scale) * w.z;
}

void fragment() {
	vec2 p = wpos.xz;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far_w = smoothstep(25.0, 120.0, dist) * 0.6;
	vec4 m = texture(ground_mask, (p - world_min) / world_extent);
	float n1 = texture(macro_noise, p * 0.0021).r;
	float n2 = texture(macro_noise, p * 0.013 + vec2(0.37, 0.71)).r;

	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float rock_w = smoothstep(0.20, 0.36, slope + (n2 - 0.5) * 0.08);
	// The Road: ragged at the edges, two cart ruts, and grass down the middle where it is little used.
	float n3 = texture(macro_noise, p * 0.11 + vec2(0.13, 0.5)).r;
	float across = (m.a - 0.5) * 16.0;
	float wear = clamp(m.r / 0.82, 0.0, 1.0);
	float road_w = smoothstep(0.15, 0.6, m.r + (n2 - 0.5) * 0.35 + (n3 - 0.5) * 0.3);
	float rut = (1.0 - smoothstep(0.18, 0.42, abs(abs(across) - 0.82 + (n3 - 0.5) * 0.15))) * road_w;
	float crown = (1.0 - smoothstep(0.25, 0.55, abs(across))) * road_w * (1.0 - smoothstep(0.45, 0.95, wear + (n3 - 0.5) * 0.3));
	float forest_w = smoothstep(0.25, 0.7, m.b + (n1 - 0.5) * 0.3);
	float town_mud = m.g * smoothstep(0.55, 0.75, n2) * 0.8;
	float mud_w = max(smoothstep(0.72, 0.85, n1) * 0.6, town_mud);

	vec4 ga = two_scale(grass_alb, p, far_w);
	vec4 gn = two_scale(grass_nrm, p, far_w);
	ga.rgb *= grass_tint * mix(0.85, 1.12, n1);
	vec4 fa = two_scale(forest_alb, p, far_w);
	vec4 fn = two_scale(forest_nrm, p, far_w);
	vec4 ma = two_scale(mud_alb, p, far_w);
	vec4 mn = two_scale(mud_nrm, p, far_w);
	vec4 ra = texture(road_alb, p * 0.22);
	// The Road is packed grey-brown earth, not red clay.
	ra.rgb = mix(vec3(dot(ra.rgb, vec3(0.3, 0.5, 0.2))), ra.rgb, 0.45) * vec3(0.92, 0.86, 0.78);
	vec4 rn = texture(road_nrm, p * 0.22);
	vec4 ka = tri(rock_alb, wpos, wnrm, 0.12);
	vec4 kn = tri(rock_nrm, wpos, wnrm, 0.12);

	// Height-aware blending: the darker crevices of one layer give way first.
	vec3 alb = ga.rgb; vec3 nrm = gn.rgb; float rough = 0.92;
	float h;
	h = clamp(forest_w * 1.4 - (1.0 - dot(fa.rgb, vec3(0.33))) * 0.4, 0.0, 1.0);
	alb = mix(alb, fa.rgb, h); nrm = mix(nrm, fn.rgb, h);
	h = clamp(mud_w * 1.4 - (1.0 - dot(ma.rgb, vec3(0.33))) * 0.4, 0.0, 1.0);
	alb = mix(alb, ma.rgb, h); nrm = mix(nrm, mn.rgb, h); rough = mix(rough, 0.8, h);
	h = clamp(road_w * 1.5 - (1.0 - dot(ra.rgb, vec3(0.33))) * 0.3, 0.0, 1.0);
	alb = mix(alb, ra.rgb, h); nrm = mix(nrm, rn.rgb, h); rough = mix(rough, 0.85, h);
	// Ruts: darker, damper, smoother where the wheels run.
	alb = mix(alb, ra.rgb * vec3(0.62, 0.6, 0.58), rut * 0.85); rough = mix(rough, 0.85, rut * 0.7);   // damp but not shiny: at a low sun shiny ruts read as white stripes
	// The grass strip between the ruts, and grass creeping in from the sides on the quiet stretches.
	float creep = road_w * (1.0 - wear) * smoothstep(0.55, 0.8, n3) * 0.7;
	float g = clamp(max(crown, creep) * 1.4 - (1.0 - dot(ga.rgb, vec3(0.33))) * 0.3, 0.0, 1.0);
	alb = mix(alb, ga.rgb * 0.92, g); nrm = mix(nrm, gn.rgb, g); rough = mix(rough, 0.92, g);
	alb = mix(alb, ka.rgb, rock_w); nrm = mix(nrm, kn.rgb, rock_w); rough = mix(rough, 0.75, rock_w);

	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}

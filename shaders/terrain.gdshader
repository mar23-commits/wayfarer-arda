// Terrain: realistic ground layers blended by slope, the ground mask (Road, town, woodland)
// and broad noise, with two texture scales to hide tiling.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/meadow.gdshaderinc"
#include "res://shaders/paths.gdshaderinc"

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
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
uniform vec3 grass_tint : source_color = vec3(0.637, 0.798, 0.679);   // MEADOW over the picture's own mean
uniform float dryness = 0.18;   // the season's straw, as on the blades (grass.gdshader)

uniform float wet = 0.0;         // after rain: darker and smoother, puddles where the ground is trodden

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Each layer is read only where it shows. The reads stand inside branches, so they are given how
// fast the ground slides past from pixel to pixel (gx, gz) instead of working it out themselves.
vec4 two_scale(sampler2D t, vec2 p, float far_w, vec2 gx, vec2 gz) {
	vec4 a = textureGrad(t, p * tile_near, gx * tile_near, gz * tile_near);
	if (far_w <= 0.0) {
		return a;
	}
	return mix(a, textureGrad(t, p * tile_far, gx * tile_far, gz * tile_far), far_w);
}

// Rock on steep faces is projected from the sides so it does not stretch.
vec4 tri(sampler2D t, vec3 p, vec3 n, float scale, vec3 gx, vec3 gz) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	gx *= scale;
	gz *= scale;
	return textureGrad(t, p.zy * scale, gx.zy, gz.zy) * w.x + textureGrad(t, p.xz * scale, gx.xz, gz.xz) * w.y + textureGrad(t, p.xy * scale, gx.xy, gz.xy) * w.z;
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

	vec3 wx = dFdx(wpos);
	vec3 wz = dFdy(wpos);
	vec2 gx = wx.xz;
	vec2 gz = wz.xz;
	vec4 ga = two_scale(grass_alb, p, far_w, gx, gz);
	vec4 gn = two_scale(grass_nrm, p, far_w, gx, gz);
	ga.rgb *= grass_tint * meadow_tone(n1, n2, dryness);

	// Height-aware blending: the darker crevices of one layer give way first.
	vec3 alb = ga.rgb; vec3 nrm = gn.rgb; float rough = 0.92;
	float h;
	if (forest_w > 0.0) {
		// The woodland floor: fallen leaves, with moss, twigs and thin grass in patches among them.
		vec2 q = p * 1.75;   // the pictures show about 2.3 m of ground
		vec4 fa = two_scale(forest_alb, q, far_w, gx * 1.75, gz * 1.75);
		vec3 fn = two_scale(forest_nrm, q, far_w, gx * 1.75, gz * 1.75).rgb;
		float lum = dot(fa.rgb, vec3(0.33));
		fa.rgb *= vec3(1.45, 1.28, 0.98) * (0.75 + 0.5 * n3);   // warm: under the trees only the blue sky lights it
		float moss_w = smoothstep(0.5, 0.62, n2 * 0.55 + n3 * 0.45);
		if (moss_w > 0.0) {
			vec3 sa = two_scale(moss_alb, q, far_w, gx * 1.75, gz * 1.75).rgb;
			h = clamp(moss_w * 1.5 - lum * 6.0, 0.0, 1.0);   // the lightest leaves lie on top of it
			fa.rgb = mix(fa.rgb, sa * vec3(0.4, 0.4, 0.19), h);
			fn = mix(fn, two_scale(moss_nrm, q, far_w, gx * 1.75, gz * 1.75).rgb, h);
		}
		h = clamp(forest_w * 1.7 - (1.0 - lum * 3.0) * 0.7 * (1.0 - forest_w), 0.0, 1.0);
		alb = mix(alb, fa.rgb, h); nrm = mix(nrm, fn, h);
	}
	if (mud_w > 0.0) {
		vec4 ma = two_scale(mud_alb, p, far_w, gx, gz);
		h = clamp(mud_w * 1.4 - (1.0 - dot(ma.rgb, vec3(0.33))) * 0.4, 0.0, 1.0);
		alb = mix(alb, ma.rgb, h); nrm = mix(nrm, two_scale(mud_nrm, p, far_w, gx, gz).rgb, h); rough = mix(rough, 0.8, h);
	}
	if (road_w > 0.0) {
		vec4 ra = textureGrad(road_alb, p * 0.22, gx * 0.22, gz * 0.22);
		// The Road is packed grey-brown earth; the picture is of dark red clay (mean 0.08, 0.03, 0.01).
		ra.rgb = mix(vec3(dot(ra.rgb, vec3(0.3, 0.5, 0.2))), ra.rgb, 0.3) * vec3(3.0, 3.5, 2.9);
		vec4 rn = textureGrad(road_nrm, p * 0.22, gx * 0.22, gz * 0.22);
		h = clamp(road_w * 1.5 - (1.0 - dot(ra.rgb, vec3(0.33))) * 0.3, 0.0, 1.0);
		alb = mix(alb, ra.rgb, h); nrm = mix(nrm, rn.rgb, h); rough = mix(rough, 0.85, h);
		// Ruts: darker, damper, smoother where the wheels run.
		alb = mix(alb, ra.rgb * vec3(0.62, 0.6, 0.58), rut * 0.85); rough = mix(rough, 0.85, rut * 0.7);   // damp but not shiny: at a low sun shiny ruts read as white stripes
		// The grass strip between the ruts, and grass creeping in from the sides on the quiet stretches.
		float creep = road_w * (1.0 - wear) * smoothstep(0.55, 0.8, n3) * 0.7;
		float g = clamp(max(crown, creep) * 1.4 - (1.0 - dot(ga.rgb, vec3(0.33))) * 0.3, 0.0, 1.0);
		alb = mix(alb, ga.rgb * 0.92, g); nrm = mix(nrm, gn.rgb, g); rough = mix(rough, 0.92, g);
	}
	// The small paths: earth trodden bare by feet, with grass and dust along its ragged edge.
	float path = path_at(p, world_min);
	if (path > 0.0 && dist < 420.0) {
		float path_w = smoothstep(0.3, 0.75, path + (n3 - 0.5) * 0.45) * (1.0 - road_w) * (1.0 - smoothstep(300.0, 420.0, dist));
		vec3 pa = textureGrad(road_alb, p * 0.31, gx * 0.31, gz * 0.31).rgb;
		pa = mix(vec3(dot(pa, vec3(0.3, 0.5, 0.2))), pa, 0.35) * vec3(3.1, 3.45, 2.75);
		h = clamp(path_w * 1.5 - (1.0 - dot(pa, vec3(0.33))) * 0.45, 0.0, 1.0);
		alb = mix(alb, pa, h * 0.94); nrm = mix(nrm, textureGrad(road_nrm, p * 0.31, gx * 0.31, gz * 0.31).rgb, h); rough = mix(rough, 0.9, h);
	}
	if (rock_w > 0.0) {
		alb = mix(alb, tri(rock_alb, wpos, wnrm, 0.12, wx, wz).rgb, rock_w);
		nrm = mix(nrm, tri(rock_nrm, wpos, wnrm, 0.12, wx, wz).rgb, rock_w); rough = mix(rough, 0.75, rock_w);
	}

	// Dry ground has next to no sheen: towards a low sun turf and road went chalky white, with the blades
	// green upon them (seen on the Road, 25 Dec 2026). Leaf litter has none: it mirrored the sky, blue.
	float shine = mix(mix(0.03, 0.1, clamp(max(road_w, mud_w) - crown, 0.0, 1.0)), 0.2, rock_w) * (1.0 - forest_w);
	if (wet > 0.0) {
		float bare = clamp(max(max(road_w, mud_w), path * 0.8) - crown, 0.0, 1.0) * (1.0 - rock_w);
		alb *= mix(1.0, mix(0.82, 0.58, max(bare, rock_w)), wet);
		rough = mix(rough, mix(0.8, 0.5, max(bare, rock_w)), wet);
		// Puddles stand in the ruts and hollows of trodden ground, flat and still.
		float pool = smoothstep(0.545, 0.61, n3 * 0.7 + n2 * 0.3 + rut * 0.16) * bare * smoothstep(0.35, 0.9, wet) * (1.0 - smoothstep(0.02, 0.06, slope));
		alb = mix(alb, alb * 0.45, pool);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), pool);
		rough = mix(rough, 0.06, pool);
		shine = mix(shine, 0.16, wet * (1.0 - forest_w));
		shine = mix(shine, 0.26, max(pool, bare * wet * 0.4));
	}

	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = shine;
}

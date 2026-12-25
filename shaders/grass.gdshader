// Grass that follows the camera: each clump wraps round a square field centred on the view,
// stands on the land read from the height map, bends in the wind and thins out where the
// ground mask says Road, town or wood.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://shaders/meadow.gdshaderinc"

uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;   // the ground's own (terrain.gdshader)
uniform sampler2D height_map : filter_linear;
uniform sampler2D ground_mask : filter_linear, repeat_disable;
#include "res://shaders/paths.gdshaderinc"
uniform sampler2D wind_noise : filter_linear_mipmap, repeat_enable;
uniform vec2 world_min = vec2(-2048.0);
uniform vec2 world_extent = vec2(4096.0);
uniform vec2 hm_res = vec2(2049.0);
uniform float field_size = 80.0;
uniform vec3 centre = vec3(0.0);
uniform float blade_height = 0.25;
uniform float inner_radius = 0.0;   // none this near the camera (the finer field stands there)
#ifdef FERNS
uniform float wind_strength = 0.12;
#else
uniform float wind_strength = 0.35;
#endif
uniform vec3 dry_col : source_color = vec3(0.52, 0.48, 0.28);
uniform float river_x = 5300.0;     // the Mitheithel's line (core/world_layout.gd river_x)
uniform float river_half = 17.0;
uniform float water_level = 6.0;
uniform float sea_level = 0.0;     // the Gulf of Lhun (core/world_layout.gd SEA_LEVEL)
uniform float loud_x = 7860.0;      // the Loudwater's line (core/world_layout.gd loudwater_x)
uniform float loud_half = 12.0;
uniform float loud_level = 26.0;
uniform float bw_x = -1640.0;       // the Brandywine (core/world_layout.gd brandywine_x)
uniform float bw_half = 23.0;
uniform float bw_level = 9.0;
uniform vec2 water_pts[12];          // the Water's line (WorldLayout.THE_WATER)
uniform float water_half = 4.0;
uniform vec4 water_box = vec4(-1e9, -1e9, 1e9, 1e9);   // round the Water's line (x, z, x, z), to skip it elsewhere
uniform vec3 pool = vec3(0.0, 0.0, -10.0);   // Bywater's pool (x, z, radius)
uniform vec3 paved[4];             // (x, z, radius): no grass on paving (WorldLayout.paved_spots)
uniform float dryness = 0.18;    // late September: some of the grass has gone to straw

// With FERNS defined (GrassField._fern_shader) the same field stands ferns on the woodland floor.
#ifdef FERNS
uniform sampler2D frond : filter_linear_mipmap, repeat_disable;
#endif

uniform bool flowers = false;     // this field is the meadow's wild flowers (GrassField.flower_mesh)
uniform float bloom = 1.0;        // 0 when nothing flowers (core/season.gd)
uniform float flower_scale = 0.31;    // flower patches: repeats per 100 m

varying float v_h;
varying float v_var;
varying vec3 v_ground;   // the colour of the ground it stands on
varying float v_soft;   // 0 near, 1 where blades are too small to tell apart
varying float v_head;   // 1 on a flower's head

float height_at(vec2 p) {
	vec2 uv = (p - world_min) / world_extent * ((hm_res - 1.0) / hm_res) + 0.5 / hm_res;
	return texture(height_map, uv).r;
}

void vertex() {
	vec3 inst = MODEL_MATRIX[3].xyz;
	// Wrap the clump into the field round the camera; stable in the world as the camera moves.
	vec2 p = inst.xz + field_size * round((centre.xz - inst.xz) / field_size);
	float r = fract(sin(dot(inst.xz, vec2(12.9898, 78.233))) * 43758.5453);
	v_var = r;
	v_h = UV.y;
	v_head = UV.x > 0.75 ? 1.0 : 0.0;
	float d = distance(p, centre.xz);
	bool none = d > field_size * 0.5 || d < inner_radius;
#ifdef FERNS
	v_head = 0.0;
	none = none || texture(ground_mask, (p - world_min) / world_extent).b < 0.3;   // only in the woods
#endif
	// Most of the work is for clumps that stand: those outside the field's circle, or where the
	// finer field stands, are folded away at once.
	if (none) {
		VERTEX = vec3(0.0);
	} else {
		float h = height_at(p);
		float e = 2.0;
		float hx = height_at(p + vec2(e, 0.0)) - height_at(p - vec2(e, 0.0));
		float hz = height_at(p + vec2(0.0, e)) - height_at(p - vec2(0.0, e));
		float slope = length(vec2(hx, hz)) / (2.0 * e);
		vec4 m = texture(ground_mask, (p - world_min) / world_extent);
		float keep = 1.0;
		// None on the Road, but a short strip down the middle where it is little used.
		float across = (m.a - 0.5) * 16.0;
		float strip = (1.0 - smoothstep(0.2, 0.45, abs(across))) * (1.0 - smoothstep(0.55, 0.85, m.r / 0.82));
		keep *= mix(1.0 - smoothstep(0.2, 0.5, m.r), 0.55 * step(0.35, r), strip);
		keep *= 1.0 - smoothstep(0.12, 0.5, path_at(p, world_min) + (fract(r * 3.7) - 0.5) * 0.2);       // nor on the small paths
		keep *= 1.0 - smoothstep(0.55, 0.9, slope);       // none on rock faces
		keep *= mix(1.0, step(0.55, r) * 0.6, m.g);       // trodden town ground: patchy and short
#ifdef FERNS
		// In drifts, thickest deep in the wood.
		float drift = texture(wind_noise, p * 0.006 + vec2(0.63, 0.21)).r;
		keep *= step(fract(r * 5.77), smoothstep(0.38, 0.6, drift) * smoothstep(0.3, 0.7, m.b) * 0.8 + 0.05 * m.b);
		keep *= 1.0 - m.g;
#else
		keep *= mix(1.0, step(0.7, r) * 0.7, m.b);        // woodland floor: sparse
#endif
		// None in the river: within its banks and below the water's top.
		float rx = river_x + sin(p.y / 310.0) * 38.0 + sin(p.y / 97.0) * 9.0;
		keep *= max(smoothstep(river_half - 1.0, river_half + 1.0, abs(p.x - rx)), smoothstep(water_level + 0.1, water_level + 0.5, h));
		float lx = loud_x - 0.3 * p.y + sin(p.y / 230.0) * 22.0 + sin(p.y / 71.0) * 5.0;
		keep *= max(smoothstep(loud_half - 1.0, loud_half + 1.0, abs(p.x - lx) * 0.958), smoothstep(loud_level + 0.1, loud_level + 0.5, h));
		float bx = bw_x + 0.1 * (p.y - 105.0) + sin(p.y / 420.0) * 40.0 + sin(p.y / 133.0) * 9.0 - sin(105.0 / 420.0) * 40.0 - sin(105.0 / 133.0) * 9.0;
		keep *= max(smoothstep(bw_half - 1.0, bw_half + 1.0, abs(p.x - bx) * 0.995), smoothstep(bw_level + 0.1, bw_level + 0.5, h));
		keep *= smoothstep(sea_level + 0.6, sea_level + 1.4, h);   // none on the shore or under the sea
		if (p.x > water_box.x && p.y > water_box.y && p.x < water_box.z && p.y < water_box.w) {
			float wd = 1e9;
			for (int i = 0; i < 11; i++) {
				vec2 a = water_pts[i];
				vec2 ab = water_pts[i + 1] - a;
				float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.01), 0.0, 1.0);
				wd = min(wd, distance(p, a + ab * t));
			}
			keep *= smoothstep(water_half - 0.5, water_half + 0.8, wd);
		}
		keep *= smoothstep(pool.z - 0.5, pool.z + 1.0, distance(p, pool.xy));
		for (int i = 0; i < 4; i++) {
			keep *= smoothstep(paved[i].z - 1.0, paved[i].z + 1.0, distance(p, paved[i].xy));
		}
		keep *= 1.0 - smoothstep(field_size * 0.32, field_size * 0.5, d);
		if (inner_radius > 0.0) {
			keep *= smoothstep(inner_radius, inner_radius + 10.0, d);
		}
		if (flowers) {   // in loose patches, on open ground: not in woods, towns or on the Road
			float patch_ = texture(wind_noise, p * flower_scale * 0.01 + vec2(0.31, 0.77)).r;
			keep *= step(1.0 - smoothstep(0.40, 0.62, patch_) * 0.95, fract(r * 7.31)) * bloom;
			keep *= step(m.b + m.g, 0.3) * step(m.r, 0.12);
		}
		float s = keep * (0.7 + r * 0.6);
		// Local blade vertex, scaled and rotated per clump.
		vec3 v = VERTEX;
		float ang = r * 6.2831;
		mat2 rot = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang)));
		v.xz = rot * v.xz;
#ifdef FERNS
		v *= blade_height * s;
		vec3 turned = vec3(rot * NORMAL.xz, NORMAL.y).xzy;
#else
		v.y *= blade_height * s;
		v.xz *= max(s, 0.001);
#endif
		// Wind.
		vec2 wuv = p * 0.02 + vec2(TIME * 0.05, TIME * 0.03);
		float w = texture(wind_noise, wuv).r - 0.5;
		float gust = sin(TIME * 1.7 + p.x * 0.15 + p.y * 0.1) * 0.15;
		v.x += (w + gust) * wind_strength * v_h * v_h;
		v.z += (w * 0.6) * wind_strength * v_h * v_h;
		v_ground = MEADOW * meadow_tone(textureLod(macro_noise, p * 0.0021, 0.0).r, textureLod(macro_noise, p * 0.013 + vec2(0.37, 0.71), 0.0).r, dryness);
		v_soft = smoothstep(8.0, 45.0, d);
		vec3 world = vec3(p.x, h - 0.04, p.y) + v;
		VERTEX = world - inst;   // the clump instances have no rotation or scale
#ifdef FERNS
		NORMAL = normalize(mix(turned, vec3(0.0, 1.0, 0.0), 0.45));
#else
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.85));
#endif
	}
}

void fragment() {
	// Dark at the root, a little lighter and yellower than the ground at the tip.
	vec3 tip = mix(v_ground * vec3(1.42, 1.42, 1.2), dry_col, step(1.0 - dryness, v_var) * 0.7);
	// At a blade's edge v_h can fall just below 0; pow() of that is no number, and glows as a white orb.
	vec3 c = mix(v_ground * 0.6, tip, pow(max(v_h, 0.0), 0.8));
	c *= 0.85 + v_var * 0.3;
	c = mix(c, v_ground * 1.15, v_soft * 0.75);   // from afar a clump melts into its meadow
	if (v_head > 0.5) {   // yarrow, hawkbit, knapweed, scabious
		float k = fract(v_var * 23.7);
		c = k < 0.4 ? vec3(0.72, 0.71, 0.64) : k < 0.65 ? vec3(0.78, 0.56, 0.07) : k < 0.85 ? vec3(0.42, 0.13, 0.36) : vec3(0.3, 0.32, 0.6);
	}
#ifdef FERNS
	vec4 leaf = texture(frond, vec2(UV.x, 1.0 - UV.y));
	ALPHA = leaf.a * (1.0 + 0.12 * max(textureQueryLod(frond, UV).x, 0.0));   // small leaves melt together from afar
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	c = mix(vec3(0.075, 0.1, 0.018), vec3(0.165, 0.19, 0.034), fract(v_var * 3.3) * 0.6 + v_h * 0.4);
	c = mix(c, vec3(0.2, 0.11, 0.04), (1.0 - smoothstep(0.75, 1.0, fract(v_var * 9.1) + 1.0 - dryness * 1.6)) * (0.4 + 0.6 * v_h));   // some have turned
	c *= leaf.r * mix(0.45, 1.0, smoothstep(0.0, 0.5, v_h));   // dark in the fern's heart
#endif
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;   // both sides of a blade are lit like the ground: turned over, they went dark
	}
	ROUGHNESS = 0.85;
	SPECULAR = 0.0;   // blades and ferns mirrored the sky, and stood blue in the shade
#ifdef FERNS
	BACKLIGHT = c * 0.6;
#else
	BACKLIGHT = vec3(0.25, 0.3, 0.1);
#endif
	AO = mix(mix(0.55, 1.0, v_soft), 1.0, v_h);
	AO_LIGHT_AFFECT = 0.6;
}

// Leaf cards: each card draws a spray of leaf shapes in the fragment shader (alpha scissor),
// lit with crown-shaped normals and light through the leaves, swaying in the wind.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;

uniform vec3 leaf_a : source_color = vec3(0.16, 0.25, 0.07);
uniform vec3 leaf_b : source_color = vec3(0.30, 0.36, 0.11);
uniform vec3 autumn : source_color = vec3(0.42, 0.36, 0.14);
uniform float autumn_amount = 0.07;   // late September: the first leaves turning
uniform float needles = 0.0;          // 1 for pine needles
uniform float wind_strength = 0.12;
uniform float alpha_cut = 0.5;

varying float v_rand;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_rand = fract(sin(dot(origin.xz + COLOR.rg * 13.0, vec2(12.9898, 78.233))) * 43758.5453);
	float h = max(VERTEX.y, 0.0);
	float sway = sin(TIME * 1.3 + origin.x * 0.2 + origin.z * 0.17) * 0.5 + sin(TIME * 2.9 + VERTEX.x * 1.7) * 0.25;
	VERTEX.x += sway * wind_strength * h * 0.08;
	VERTEX.z += sway * wind_strength * h * 0.05;
	// Flutter of single cards.
	VERTEX += NORMAL * sin(TIME * 6.0 + COLOR.r * 40.0) * 0.03;
}

// Distance to an ellipse-ish leaf centred at c, along direction a.
float leaf(vec2 uv, vec2 c, float a, vec2 size) {
	vec2 d = uv - c;
	vec2 r = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
	r /= size;
	// Pointed tip: narrow the far end.
	r.y *= 1.0 + max(r.x, 0.0) * 0.6;
	return dot(r, r);
}

void fragment() {
	vec2 uv = UV;
	float best = 10.0;
	float pick = 0.0;
	if (needles > 0.5) {
		// Pine: many thin needles radiating from twigs.
		for (int i = 0; i < 14; i++) {
			float fi = float(i);
			vec2 c = vec2(hash12(vec2(fi, 1.3)), hash12(vec2(fi, 7.1))) * 0.8 + 0.1;
			float a = hash12(vec2(fi, 3.7)) * 6.2831;
			float l = leaf(uv, c, a, vec2(0.2, 0.012));
			if (l < best) { best = l; pick = hash12(vec2(fi, 9.0)); }
		}
	} else {
		for (int i = 0; i < 16; i++) {
			float fi = float(i);
			vec2 c = vec2(hash12(vec2(fi, 1.3) + COLOR.rg), hash12(vec2(fi, 7.1) + COLOR.rg)) * 0.76 + 0.12;
			float a = hash12(vec2(fi, 3.7)) * 6.2831;
			float s = 0.055 + hash12(vec2(fi, 5.5)) * 0.035;
			float l = leaf(uv, c, a, vec2(s, s * 0.5));
			if (l < best) { best = l; pick = hash12(vec2(fi, 9.0)); }
		}
	}
	float edge = length(uv - 0.5) * 2.0;
	ALPHA = step(best, 1.0) * step(edge, 1.05);
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	vec3 c = mix(leaf_a, leaf_b, pick);
	c = mix(c, autumn, step(1.0 - autumn_amount, fract(pick * 7.0 + v_rand)) * (1.0 - needles));
	c *= 0.8 + 0.4 * v_rand;
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.9;
	AO = 0.85;
}

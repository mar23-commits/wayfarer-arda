// Leaf cards: each card shows one quarter of a pre-drawn leaf atlas (alpha scissor), lit with
// crown-shaped normals and light through the leaves, swaying in the wind.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 leaf_a : source_color = vec3(0.16, 0.25, 0.07);
uniform vec3 leaf_b : source_color = vec3(0.30, 0.36, 0.11);
uniform vec3 autumn : source_color = vec3(0.42, 0.36, 0.14);
uniform float autumn_amount = 0.07;   // late September: the first leaves turning
uniform float needles = 0.0;          // 1 for pine needles
uniform float leaf_left = 1.0;        // share of broad leaves still on the tree (core/season.gd)
uniform float wind_strength = 0.12;
uniform float hedge = 0.0;            // 1 on a hedge: it stirs alike all over, however high its hill
uniform float alpha_cut = 0.5;

varying float v_rand;
varying vec2 v_quad;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_rand = fract(sin(dot(origin.xz + COLOR.rg * 13.0, vec2(12.9898, 78.233))) * 43758.5453);
	v_quad = vec2(step(0.5, COLOR.r), step(0.5, COLOR.g)) * 0.5;
	float h = mix(max(VERTEX.y, 0.0), 1.5, hedge);
	float sway = sin(TIME * 1.3 + origin.x * 0.2 + origin.z * 0.17) * 0.5 + sin(TIME * 2.9 + VERTEX.x * 1.7) * 0.25;
	VERTEX.x += sway * wind_strength * h * 0.08;
	VERTEX.z += sway * wind_strength * h * 0.05;
	VERTEX += NORMAL * sin(TIME * 6.0 + COLOR.r * 40.0) * 0.03;
}

void fragment() {
	vec4 t = texture(atlas, v_quad + clamp(UV, 0.01, 0.99) * 0.5);
	ALPHA = t.a;
	// Fallen leaves: whole sprays go, by their own random number, as the share left drops.
	if (needles < 0.5 && fract(v_rand * 13.17) >= leaf_left) {
		discard;
	}
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	float pick = t.r;
	vec3 c = mix(leaf_a, leaf_b, pick);
	c = mix(c, autumn, step(1.0 - autumn_amount, fract(pick * 7.0 + v_rand)) * (1.0 - needles));
	c *= (0.8 + 0.4 * v_rand) * t.g;
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;   // cards seen from behind keep the crown's light: turned over, they went dark
	}
	ROUGHNESS = 0.7;
	SPECULAR = 0.0;   // no sky glare: on the leaves turned away it made pale grey patches
	BACKLIGHT = c * 0.5;
	AO = 0.85;
}

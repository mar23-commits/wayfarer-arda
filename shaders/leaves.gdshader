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
varying float v_deep;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_rand = fract(sin(dot(origin.xz + COLOR.rg * 13.0, vec2(12.9898, 78.233))) * 43758.5453);
	v_quad = vec2(step(0.5, COLOR.r), step(0.5, COLOR.g)) * 0.5;
	float h = mix(max(VERTEX.y, 0.0), 1.5, hedge);
	float sway = sin(TIME * 1.3 + origin.x * 0.2 + origin.z * 0.17) * 0.5 + sin(TIME * 2.9 + VERTEX.x * 1.7) * 0.25;
	float free = COLOR.b;   // 0 where a spray is held by its limb: the leaves never leave the tree
	v_deep = COLOR.a;
	VERTEX.x += sway * wind_strength * h * 0.08 * free;
	VERTEX.z += sway * wind_strength * h * 0.05 * free;
	VERTEX += NORMAL * sin(TIME * 6.0 + COLOR.r * 40.0) * 0.03 * free;
}

void fragment() {
	vec4 t = texture(atlas, v_quad + clamp(UV, 0.01, 0.99) * 0.5);
	// Small leaves melt together from afar; without this the crowns would thin out with distance.
	ALPHA = t.a * (1.0 + 0.09 * max(textureQueryLod(atlas, v_quad + UV * 0.5).x, 0.0));
	// Fallen leaves: one by one, by their own number, as the share left drops; the twigs stay.
	if (needles < 0.5 && t.b < 0.5 && fract(t.r * 13.17 + v_rand) >= leaf_left) {
		discard;
	}
	// Leaves right before the camera melt away, so a branch never blocks the view.
	if (!IN_SHADOW_PASS) {
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (length(VERTEX) < mix(1.2, 2.6, grain)) {
			discard;
		}
	}
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	float pick = t.r;
	vec3 c = mix(leaf_a, leaf_b, pick);
	c = mix(c, autumn, step(1.0 - autumn_amount, fract(pick * 7.0 + v_rand)) * (1.0 - needles));
	c = mix(c, vec3(0.13, 0.1, 0.075), step(0.5, t.b));   // the twig
	c *= (0.8 + 0.4 * v_rand) * t.g * mix(0.5, 1.0, v_deep);
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;   // cards seen from behind keep the crown's light: turned over, they went dark
	}
	ROUGHNESS = 0.7;
	SPECULAR = 0.0;   // no sky glare: on the leaves turned away it made pale grey patches
	BACKLIGHT = c * 0.5;
	AO = 0.85;
}

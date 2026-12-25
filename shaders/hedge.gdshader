// The body of a hedge (world/hedge.gd): solid, painted with two layers of close leaves (LeafAtlas.dense) over the
// dark inside, so it reads as leaves and nothing shows through it.
shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 leaf_a : source_color = vec3(0.1, 0.18, 0.05);
uniform vec3 leaf_b : source_color = vec3(0.22, 0.3, 0.09);
uniform vec3 autumn : source_color = vec3(0.42, 0.36, 0.14);
uniform vec3 twigs : source_color = vec3(0.2, 0.17, 0.12);
uniform float autumn_amount = 0.07;
uniform float leaf_left = 1.0;   // in winter the twigs show (core/season.gd hedge_leaves)

vec3 leaf(vec4 t) {
	return mix(mix(leaf_a, leaf_b, t.r), autumn, step(1.0 - autumn_amount, fract(t.r * 7.0))) * t.g;
}

void fragment() {
	vec4 deep = texture(atlas, UV * 0.95 + vec2(0.37, 0.21));
	vec4 near = texture(atlas, vec2(UV.y, UV.x) * 0.77);
	vec3 inside = mix(twigs, leaf_a, leaf_left) * 0.5;
	vec3 c = mix(inside, leaf(deep) * 0.8, deep.a * leaf_left);
	c = mix(c, leaf(near) * 1.1, near.a * leaf_left);
	float high = clamp(COLOR.g, 0.0, 1.0);
	ALBEDO = c * mix(0.7, 1.1, high);   // darker down by the ground
	ROUGHNESS = 0.8;
	SPECULAR = 0.0;
	AO = mix(0.6, 1.0, high);
	BACKLIGHT = c * 0.4;
}

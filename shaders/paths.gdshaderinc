// The small trodden paths (core/path_map.gd): how worn the ground is at p, 0 to 1.
uniform sampler2D path_atlas : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D path_index : filter_nearest, repeat_disable, hint_default_black;

float path_at(vec2 p, vec2 from_corner) {
	vec2 q = (p - from_corner) / 64.0;
	vec2 cell = texelFetch(path_index, ivec2(floor(q)), 0).rg * 255.0;
	if (cell.x < 0.5) {
		return 0.0;
	}
	vec2 px = (floor(cell + 0.5) - 1.0) * 130.0 + 1.0 + fract(q) * 128.0;
	return textureLod(path_atlas, px / vec2(textureSize(path_atlas, 0)), 0.0).r;
}

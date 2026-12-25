shader_type spatial;
render_mode cull_disabled;
// One piece of a horse's harness (world/saddle.gd): what lies between `back` and `front` along the horse
// and no further than `down` below its back, with a hem, set out from the hide by its thickness.
uniform float back;
uniform float front;
uniform float down;
uniform float thick;
uniform float rise;       // how high the saddle-bow and the cantle stand
uniform float rough;
uniform vec3 colour : source_color;
uniform vec3 hem : source_color;
uniform sampler2D weave : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

void vertex() {
	float t = (UV2.x - back) / (front - back);
	float ends = smoothstep(0.24, 0.03, t) * smoothstep(-0.1, 0.03, t) + smoothstep(0.76, 0.97, t) * smoothstep(1.1, 0.97, t);
	float over = smoothstep(0.13, 0.0, UV2.y);
	VERTEX += NORMAL * thick + vec3(0.0, rise * ends * over, 0.0);
}

void fragment() {
	// A cloth's corners are rounded; so is the flap of a saddle.
	vec2 mid = vec2((back + front) * 0.5, 0.0);
	vec2 half_size = vec2((front - back) * 0.5, down);
	float r = min(0.07, half_size.x * 0.9);
	vec2 q = abs(UV2 - mid) - half_size + r;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	if (edge > 0.0) {
		discard;
	}
	float seam = smoothstep(-0.026, -0.022, edge);
	ALBEDO = mix(colour, hem, seam) * (0.86 + 0.14 * smoothstep(-0.2, 0.05, -UV2.y));
	NORMAL_MAP = texture(weave, UV2 * vec2(3.0, 3.0)).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}

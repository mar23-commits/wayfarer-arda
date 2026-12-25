// Daylight standing in dusty air under an opening in a vault: brightest up by the opening, gone at the edges.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.94, 0.8);
uniform float strength = 0.16;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	ALBEDO = colour * strength * edge * mix(1.0, 0.25, UV.y * 2.0);
}

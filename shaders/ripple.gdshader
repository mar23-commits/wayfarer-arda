// A ring going out over still water (world/swimming.gd): it bends the light at its crest, no more.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float strength = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float wave = sin((far - 0.86) * 26.0);
	float band = smoothstep(0.35, 0.8, far) * (1.0 - smoothstep(0.86, 1.0, far));
	vec3 out_ward = normalize(vec3(at.x, 0.0, at.y) + vec3(0.0001, 0.0, 0.0));
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + out_ward * wave * 0.35 * band);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = vec3(0.2, 0.24, 0.24);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	ALPHA = band * strength * (0.22 + 0.3 * max(wave, 0.0));
}

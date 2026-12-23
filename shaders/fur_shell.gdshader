// Fur made of shells: the body is drawn once solid, then several times pushed out along its
// normals, each time keeping only the strands that reach that far. Strands thin toward the tip
// and droop a little; the roots are shaded darker. Colour comes from the mesh's vertex colours
// (the wolf's saddle, pale belly and legs) or from a texture.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley;

uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap;
uniform bool use_tex = false;
uniform float shell = 0.0;          // 0: the skin itself; up to 1: the tips of the fur
uniform float fur_length = 0.035;
uniform float density = 260.0;      // strands across the UV square
uniform float droop = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 n = normalize(NORMAL);
	VERTEX += n * fur_length * shell;
	VERTEX.y -= fur_length * droop * shell * shell;
}

void fragment() {
	vec3 base = use_tex ? texture(albedo_tex, UV).rgb : pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec2 g = UV * density;
	vec2 cell = floor(g);
	float strand = hash(cell);
	// Each strand has its own length; it thins toward the tip.
	float len = 0.45 + 0.55 * strand;
	float r = length(fract(g) - 0.5);
	if (shell > 0.0) {
		float keep = step(shell, len) * step(r, 0.55 * (1.0 - shell / len) + 0.08);
		if (keep < 0.5) {
			discard;
		}
	}
	// Tips catch light and are a little lighter (or darker for black-tipped guard hairs).
	float tip = shell;
	float guard = step(0.86, hash(cell + 17.0));
	vec3 col = base * tint * (use_tex ? 0.8 + 0.25 * tip : 0.6 + 0.45 * tip) * (1.0 + 0.12 * (strand - 0.5));
	col = mix(col, col * 0.35, guard * tip);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	RIM = use_tex ? 0.12 : 0.35;
	RIM_TINT = 0.6;
	BACKLIGHT = use_tex ? vec3(0.0) : vec3(0.12) * base;
}

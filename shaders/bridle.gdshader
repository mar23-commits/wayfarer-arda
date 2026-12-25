shader_type spatial;
render_mode cull_disabled;
// A headstall on the horse's own head (world/saddle.gd): UV2 is the way from the poll to the muzzle and
// across it (up the face), in metres; straps lie over the nose, behind the ears and down the cheeks.
uniform vec3 colour : source_color = vec3(0.17, 0.095, 0.05);
const float HALF = 0.013;

void vertex() {
	VERTEX += NORMAL * 0.007;
}

void fragment() {
	float nose = abs(UV2.x - 0.34);
	float crown = abs(UV2.x - 0.05 + UV2.y * 0.25);
	float brow = UV2.y > -0.02 ? abs(UV2.x - 0.078) : 1.0;
	float cheek = UV2.x > 0.05 && UV2.x < 0.34 ? abs(UV2.y + 0.015) : 1.0;
	float d = min(min(nose, crown), min(cheek, brow));
	if (d > HALF) {
		discard;
	}
	ALBEDO = colour * (0.8 + 0.4 * smoothstep(HALF, 0.0, d));
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}

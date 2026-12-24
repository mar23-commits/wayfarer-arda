// A farm animal with no bones: its neck bends down to feed. `feed` 0 is standing, 1 is head down;
// everything ahead of and above the neck's root turns about it, more the further out it is.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 neck = vec2(0.5, 0.2);     // metres: the neck's root, up and forward
uniform float reach = 0.3;              // metres from the root over which the bend comes on
uniform float most = 1.2;               // radians at full feed
uniform vec2 drop = vec2(0.0);          // metres the head comes down, and forward, at full feed
instance uniform float feed = 0.0;

void vertex() {
	float ahead = dot(vec2(VERTEX.y, VERTEX.z) - neck, normalize(vec2(0.45, 1.0)));
	float on = smoothstep(-reach * 0.4, reach, ahead) * smoothstep(neck.x * 0.5, neck.x * 0.75, VERTEX.y);
	float k = on * feed * most;
	vec2 q = vec2(VERTEX.z - neck.y, VERTEX.y - neck.x);
	float c = cos(k);
	float s = sin(k);
	VERTEX.z = neck.y + q.x * c + q.y * s;
	VERTEX.y = neck.x - q.x * s + q.y * c;
	VERTEX.y -= drop.x * on * feed;
	VERTEX.z += drop.y * on * feed;
	NORMAL.yz = vec2(-NORMAL.z * s + NORMAL.y * c, NORMAL.z * c + NORMAL.y * s);
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint;
	ROUGHNESS = 0.85;
}

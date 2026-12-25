// An animal with no bones. `feed` 0 is standing, 1 is head down: everything ahead of and above the
// neck's root turns about it, more the further out it is. `gait`: where in its step it is, how far the
// legs swing (radians), and 1 for a run (front and back legs in pairs) or 0 for a walk (crosswise).
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 neck = vec2(0.5, 0.2);     // metres: the neck's root, up and forward
uniform float reach = 0.3;              // metres from the root over which the bend comes on
uniform float most = 1.2;               // radians at full feed
uniform vec2 drop = vec2(0.0);          // metres the head comes down, and forward, at full feed
uniform vec4 legs = vec4(0.0);          // the hip's height, the front legs' z, the back legs' z
uniform vec2 between = vec2(0.0);       // the x midway between the front legs, and the back legs
instance uniform float feed = 0.0;
instance uniform vec3 gait = vec3(0.0);

void vertex() {
	if (legs.x > 0.0 && gait.y > 0.001) {
		bool fore = VERTEX.z > (legs.y + legs.z) * 0.5;
		bool left = VERTEX.x > (fore ? between.x : between.y);
		float root = fore ? legs.y : legs.z;
		float half_gap = (legs.y - legs.z) * 0.5;
		float on = smoothstep(legs.x * 1.05, legs.x * 0.5, VERTEX.y) * smoothstep(half_gap * 1.25, half_gap * 0.7, abs(VERTEX.z - root));
		float walk = (fore == left) ? 0.0 : PI;
		float run = (fore ? 0.0 : PI) + (left ? 0.45 : 0.0);
		float ph = gait.x + mix(walk, run, gait.z);
		float a = sin(ph) * gait.y * on;
		vec2 q = vec2(VERTEX.z - root, VERTEX.y - legs.x);
		VERTEX.z = root + q.x * cos(a) - q.y * sin(a);
		VERTEX.y = legs.x + q.x * sin(a) + q.y * cos(a);
		VERTEX.y += max(0.0, cos(ph)) * gait.y * legs.x * 0.35 * smoothstep(legs.x * 0.7, 0.0, VERTEX.y) * on;   // the foot is lifted as it comes forward
	}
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

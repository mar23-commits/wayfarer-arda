// A bird on the wing. UV.x is how far out along the wing a point is (0 on the body, 1 at the tip); the
// wing beats at the shoulder, and its outer half follows a little behind. INSTANCE_CUSTOM: where in its
// beat this bird is, beats a second, and the share of the time it glides.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
const float ELBOW = 0.42;

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	float beat = TIME * INSTANCE_CUSTOM.y * (0.94 + 0.12 * own) + own * 7.0;
	float share = INSTANCE_CUSTOM.z;
	float still = share <= 0.0 ? 0.0 : smoothstep(-0.12, 0.12, 0.5 + 0.5 * sin(TIME * 0.7 + own * 40.0) - (1.0 - share));
	float far = mix(0.62, 0.04, still);
	float up = mix(0.08, 0.14, still);
	float a = sin(TAU * beat) * far + up;
	float b = sin(TAU * beat - 1.1) * far * 1.25 + up * 0.4;
	float u = UV.x;
	if (u > 0.0) {
		float inner = min(u, ELBOW);
		float outer = max(u - ELBOW, 0.0);
		VERTEX.x = sign(VERTEX.x) * (inner * cos(a) + outer * cos(b));
		VERTEX.y += inner * sin(a) + outer * sin(b);
		VERTEX.z += outer * (0.12 + 0.25 * abs(cos(TAU * beat)) * (1.0 - still));   // the hand sweeps back
		NORMAL = normalize(vec3(-sign(VERTEX.x) * sin(u < ELBOW ? a : b), 1.0, 0.0));
	}
	VERTEX.y -= sin(TAU * beat) * 0.07 * (1.0 - still);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}

// Falling rain (world/rain.gd): each drop a thin streak standing along its fall, turned to the eye.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 light = vec3(0.6);

void vertex() {
	vec3 fall = normalize(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(fall, CAMERA_POSITION_WORLD - at));
	float d = distance(CAMERA_POSITION_WORLD, at);
	vec3 world = at + fall * VERTEX.y + side * VERTEX.x * (1.0 + d * 0.05);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	COLOR.a = smoothstep(1.0, 4.5, d) * (1.0 - smoothstep(10.0, 16.0, d));
}

void fragment() {
	float along = 1.0 - abs(UV.y * 2.0 - 1.0);
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = light;
	ALPHA = COLOR.a * along * across * 0.5;
}

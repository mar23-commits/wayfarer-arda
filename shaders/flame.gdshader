// Flames for every fire (world/fire.gd): a card that turns to the eye about the upright, on which
// tongues of fire rise, split and tear off, yellow at the root and deep red at the tips.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform float strength = 1.0;      // 1 burning, 0 out
instance uniform float seed = 0.0;

varying float vseed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 1.7) * 0.15;
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	to.y = 0.0;
	to = normalize(to + vec3(0.0001, 0.0, 0.0));
	vec3 side = vec3(to.z, 0.0, -to.x);
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 world = at + side * VERTEX.x * sx + vec3(0.0, VERTEX.y * sy, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	vseed = seed;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;                 // 0 at the root
	float t = TIME * 1.25 + vseed * 7.0;
	// The whole flame leans and wavers, more the higher it is.
	x += (fbm(vec2(vseed * 3.0, y * 1.3 - t * 0.9)) - 0.5) * 1.1 * y;
	float n = fbm(vec2(x * 2.6 + vseed * 11.0, y * 2.0 - t * 1.7));
	float fine = fbm(vec2(x * 6.0 - vseed * 5.0, y * 4.2 - t * 2.9));
	// Tongues: taller towards the middle, each column of its own height, gently changing.
	float tall = (0.45 + 0.6 * noise(vec2(x * 3.4 + vseed * 9.0, t * 0.55))) * (1.0 - 0.75 * x * x) * (0.35 + 0.65 * strength);
	float heat = (1.0 - y / max(tall, 0.05)) + (n - 0.5) * 1.1 + (fine - 0.5) * 0.5;
	heat *= smoothstep(1.0, 0.55, abs(x)) * smoothstep(0.0, 0.07, y);
	float body = smoothstep(0.05, 0.5, heat) * strength;
	vec3 c = mix(vec3(0.75, 0.09, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.1, 0.45, heat));
	c = mix(c, vec3(1.0, 0.72, 0.28), smoothstep(0.45, 0.95, heat));
	ALBEDO = c * (1.0 + 1.6 * smoothstep(0.3, 1.0, heat));
	ALPHA = body * 0.8;
}

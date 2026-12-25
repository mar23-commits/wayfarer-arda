shader_type canvas_item;
// The map page's land: the painting where the hero has been, bare parchment where they have not, with an
// uneven edge between, as of a map still being drawn.
uniform sampler2D seen : filter_linear, repeat_disable;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * vec2(144.0, 32.0);      // squares of the seen map
	float n = noise(at * 2.3) * 0.6 + noise(at * 7.0) * 0.4;
	float known = smoothstep(0.35, 0.62, texture(seen, UV).r + (n - 0.5) * 0.5);
	vec3 bare = mix(vec3(0.86, 0.785, 0.62), vec3(0.93, 0.87, 0.73), noise(at * 0.7) * 0.7 + n * 0.3);
	COLOR = vec4(mix(bare, texture(TEXTURE, UV).rgb, known), 1.0);
}

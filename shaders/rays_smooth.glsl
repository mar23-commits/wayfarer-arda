#[compute]
#version 450
// Smooths the few rays of shaders/rays.glsl over neighbours of the same depth (an a-trous filter, two
// rounds), then lays the shade over the picture at full size.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D shade_tex;      // open sky, sunlit, depth
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D colour_tex;
layout(rgba16f, set = 0, binding = 3) uniform restrict writeonly image2D out_img;

layout(push_constant, std430) uniform P {
	vec2 size;
	int step_dots;      // 1 and 2 the rounds, 0 laying it over the picture
	float near;
	float strength;
	float seen;
	float far_end;    // near divided by far: what the depth of the farthest thing lacks of nothing
	float spare;
} p;

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (at.x >= int(p.size.x) || at.y >= int(p.size.y)) {
		return;
	}
	ivec2 small = textureSize(shade_tex, 0);
	if (p.step_dots > 0) {
		vec4 own = texelFetch(shade_tex, at, 0);
		vec3 sum = vec3(own.rg, 1.0) * 0.375;
		const float K[3] = float[](0.375, 0.25, 0.0625);
		for (int y = -2; y <= 2; y++) {
			for (int x = -2; x <= 2; x++) {
				if (x == 0 && y == 0) {
					continue;
				}
				vec4 s = texelFetch(shade_tex, clamp(at + ivec2(x, y) * p.step_dots, ivec2(0), small - 1), 0);
				float w = K[abs(x)] * K[abs(y)] * exp(-min(abs(s.b - own.b) / (0.03 * own.b + 0.02), 20.0));
				sum += vec3(s.rg, 1.0) * w;
			}
		}
		imageStore(out_img, at, vec4(sum.rg / sum.b, own.b, 1.0));
		return;
	}
	vec2 uv = (vec2(at) + 0.5) / p.size;
	vec4 c = texelFetch(colour_tex, at, 0);
	float z = p.near / (max(texelFetch(depth_tex, at, 0).r, 0.0) + p.far_end);
	if (z < p.seen) {
		vec2 q = uv * vec2(small) - 0.5;
		ivec2 b = ivec2(floor(q));
		vec2 f = q - vec2(b);
		vec3 sum = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			ivec2 o = ivec2(i & 1, i >> 1);
			vec4 s = texelFetch(shade_tex, clamp(b + o, ivec2(0), small - 1), 0);
			float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y) + 0.001;
			w *= exp(-min(abs(s.b - z) / (0.03 * z + 0.02), 20.0)) + 0.0001;
			sum += vec3(s.rg, 1.0) * w;
		}
		sum /= sum.z;
		// Only the sky's light is kept out; what the sun shines on stays bright.
		float open = mix(1.0, sum.x, p.strength * (1.0 - 0.75 * sum.y));
		open = mix(open, 1.0, smoothstep(0.7, 1.0, z / p.seen));
		c.rgb *= open;
	}
	imageStore(out_img, at, c);
}

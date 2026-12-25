#[compute]
#version 450
// What a camera does to a picture (world/camera_effects.gd): motion blur over each thing's own speed,
// colours that part toward the edges, dark corners, grain. Runs on the light itself, before the tone curve.
// Motion blur after McGuire (2012) and Jimenez (2014): the fastest speed of each tile and its neighbours
// says how far to look, and depth says what may smear over what.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D colour_tex;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D speed_tex;
layout(set = 0, binding = 3) uniform sampler2D tile_tex;
layout(rgba16f, set = 0, binding = 4) uniform restrict writeonly image2D out_img;

layout(push_constant, std430) uniform P {
	vec2 size;
	int pass_no;      // 0 the picture kept, 1 fastest in each tile, 2 fastest among neighbours, 3 the effects
	int tile;
	float shutter;
	float fringe;
	float vignette;
	float grain;
	float time;
	float near;
	vec2 lens;        // how wide the view is: half its width and height a metre off
	vec4 back[3];     // from the camera as it is to the camera as it was a frame ago (rows)
} p;

float hash(vec2 q) {
	return fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
}

// The way a dot went in this frame, in dots, no longer than a tile.
vec2 speed(vec2 uv) {
	vec2 v = textureLod(speed_tex, uv, 0.0).xy;
	if (v.x <= -0.99 && v.y <= -0.99) {
		// The engine leaves whatever stands still at (-1, -1): only the camera moves it, so its depth tells
		// where it was.
		float z = min(p.near / max(textureLod(depth_tex, uv, 0.0).r, 0.000001), 100000.0);
		vec4 here = vec4((uv.x * 2.0 - 1.0) * p.lens.x * z, (1.0 - uv.y * 2.0) * p.lens.y * z, -z, 1.0);
		vec3 was = vec3(dot(p.back[0], here), dot(p.back[1], here), dot(p.back[2], here));
		if (was.z > -0.01) {
			return vec2(0.0);
		}
		vec2 then = vec2(was.x / (-was.z * p.lens.x), -was.y / (-was.z * p.lens.y)) * 0.5 + 0.5;
		v = uv - then;
	}
	if (any(isnan(v)) || any(isinf(v)) || max(abs(v.x), abs(v.y)) > 1.0) {
		return vec2(0.0);
	}
	v *= p.size * p.shutter;
	float l = length(v);
	return l > float(p.tile) ? v * (float(p.tile) / l) : v;
}

float away(vec2 uv) {      // metres from the camera
	return p.near / max(textureLod(depth_tex, uv, 0.0).r, 0.000001);
}

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	ivec2 full = imageSize(out_img);
	if (at.x >= full.x || at.y >= full.y) {
		return;
	}
	if (p.pass_no == 0) {
		imageStore(out_img, at, texelFetch(colour_tex, at, 0));
		return;
	}
	if (p.pass_no == 1) {
		vec2 most = vec2(0.0);
		for (int y = 0; y < p.tile; y += 2) {
			for (int x = 0; x < p.tile; x += 2) {
				vec2 v = speed((vec2(at * p.tile + ivec2(x, y)) + 0.5) / p.size);
				if (dot(v, v) > dot(most, most)) {
					most = v;
				}
			}
		}
		imageStore(out_img, at, vec4(most, 0.0, 1.0));
		return;
	}
	if (p.pass_no == 2) {
		vec2 most = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 v = texelFetch(tile_tex, clamp(at + ivec2(x, y), ivec2(0), full - 1), 0).xy;
				if (dot(v, v) > dot(most, most)) {
					most = v;
				}
			}
		}
		imageStore(out_img, at, vec4(most, 0.0, 1.0));
		return;
	}
	vec2 uv = (vec2(at) + 0.5) / p.size;
	vec4 own = textureLod(colour_tex, uv, 0.0);
	vec3 c = own.rgb;
	if (p.shutter > 0.0) {
		vec2 fast = texelFetch(tile_tex, at / p.tile, 0).xy;
		float reach = length(fast);
		if (reach > 0.75) {
			float mine = length(speed(uv));
			float here = away(uv);
			const int N = 11;
			float shift = hash(vec2(at)) - 0.5;
			float w = 1.0 / max(mine, 0.5);
			vec3 sum = c * w;
			for (int i = 0; i < N; i++) {
				if (i == N / 2) {
					continue;
				}
				float t = mix(-0.5, 0.5, (float(i) + shift + 0.5) / float(N));
				vec2 q = uv + fast * t / p.size;
				if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
					continue;
				}
				float far = length(fast * t);
				float there = away(q);
				float theirs = length(speed(q));
				float soft = 0.04 * here + 0.02;
				float front = clamp(1.0 - (there - here) / soft, 0.0, 1.0);      // it stands before this dot
				float behind = clamp(1.0 - (here - there) / soft, 0.0, 1.0);
				float s = front * clamp(1.0 - far / max(theirs, 0.01), 0.0, 1.0)
						+ behind * clamp(1.0 - far / max(mine, 0.01), 0.0, 1.0)
						+ (1.0 - smoothstep(0.95 * mine, 1.05 * mine + 0.01, far)) * (1.0 - smoothstep(0.95 * theirs, 1.05 * theirs + 0.01, far)) * 2.0;
				sum += textureLod(colour_tex, q, 0.0).rgb * s;
				w += s;
			}
			c = sum / w;
		}
	}
	vec2 mid = uv - 0.5;
	float r2 = dot(mid, mid);
	if (p.fringe > 0.0) {
		vec2 off = mid * r2 * p.fringe;
		c.r = mix(c.r, textureLod(colour_tex, uv + off, 0.0).r, 0.85);
		c.b = mix(c.b, textureLod(colour_tex, uv - off, 0.0).b, 0.85);
	}
	c *= 1.0 - p.vignette * smoothstep(0.12, 0.55, r2);
	if (p.grain > 0.0) {      // stronger in the shade, as on film, and never in the same place twice
		float g = hash(vec2(at) + fract(p.time * 7.31) * 311.0) + hash(vec2(at.yx) + fract(p.time * 3.17) * 173.0) - 1.0;
		float light = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c *= 1.0 + g * p.grain / (1.0 + light * 2.5);
	}
	imageStore(out_img, at, vec4(max(c, vec3(0.0)), own.a));
}

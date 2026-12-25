#[raygen]
#version 460
#extension GL_EXT_ray_tracing : require
// Ray-traced ambient occlusion (world/ray_shade.gd): from each dot of the picture a few rays go out over
// the half-sphere its surface faces, against the real walls, roofs, trunks and ground (world/ray_land.gd),
// and one goes to the sun. What the rays meet close by keeps the sky's light from that dot.

layout(set = 0, binding = 0) uniform accelerationStructureEXT land;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D normal_tex;
layout(rgba16f, set = 0, binding = 3) uniform restrict writeonly image2D out_img;

layout(push_constant, std430) uniform P {
	vec4 view[3];     // the camera's place and way (rows)
	vec2 lens;        // half the view's width and height a metre off
	float near;
	float reach;      // metres a ray goes
	vec3 sun;         // the way to it; no length when it is down
	float turn;       // a new turn of the rays each frame
	int rays;
	float seen;       // metres from the camera within which there is something to meet
	float far_end;    // near divided by far: what the depth of the farthest thing lacks of nothing
	float spare;
} p;

layout(location = 0) rayPayloadEXT float met;

float hash(vec2 q) {
	return fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
}

void main() {
	ivec2 at = ivec2(gl_LaunchIDEXT.xy);
	vec2 uv = (vec2(at) + 0.5) / vec2(gl_LaunchSizeEXT.xy);
	float z = p.near / (max(textureLod(depth_tex, uv, 0.0).r, 0.0) + p.far_end);
	if (z > p.seen) {
		imageStore(out_img, at, vec4(1.0, 1.0, min(z, 60000.0), 1.0));
		return;
	}
	vec4 here = vec4((uv.x * 2.0 - 1.0) * p.lens.x * z, (1.0 - uv.y * 2.0) * p.lens.y * z, -z, 1.0);
	vec3 from = vec3(dot(p.view[0], here), dot(p.view[1], here), dot(p.view[2], here));
	vec3 nv = textureLod(normal_tex, uv, 0.0).xyz * 2.0 - 1.0;
	vec3 n = normalize(vec3(dot(p.view[0].xyz, nv), dot(p.view[1].xyz, nv), dot(p.view[2].xyz, nv)));
	vec3 eye = normalize(vec3(p.view[0].w, p.view[1].w, p.view[2].w) - from);
	if (dot(n, eye) < -0.15) {      // a wall seen from what its mesh takes for its back
		n = -n;
	}
	from += n * (0.02 + 0.003 * z);
	vec3 side = normalize(abs(n.y) < 0.9 ? cross(n, vec3(0.0, 1.0, 0.0)) : cross(n, vec3(1.0, 0.0, 0.0)));
	vec3 up = cross(side, n);
	float a = hash(vec2(at) + p.turn * 5.588238);
	float b = hash(vec2(at.yx) + 47.0 + p.turn * 3.127);
	float shade = 0.0;
	for (int i = 0; i < p.rays; i++) {
		float u = (float(i) + a) / float(p.rays);          // more rays along the normal, where most light comes from
		float turn = 6.2831853 * fract(b + float(i) * 0.61803399);
		float r = sqrt(u);
		vec3 dir = side * (r * cos(turn)) + up * (r * sin(turn)) + n * sqrt(1.0 - u);
		met = -1.0;
		traceRayEXT(land, gl_RayFlagsOpaqueEXT, 0xFF, 0, 0, 0, from, 0.01, dir, p.reach, 0);
		if (met >= 0.0) {
			float f = met / p.reach;
			shade += 1.0 - f * f;
		}
	}
	float lit = 0.0;
	if (dot(p.sun, n) > 0.0) {
		met = -1.0;
		traceRayEXT(land, gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT, 0xFF, 0, 0, 0, from, 0.01, normalize(p.sun), 60.0, 0);
		lit = met < 0.0 ? clamp(dot(p.sun, n) * 3.0 * length(p.sun), 0.0, 1.0) : 0.0;
	}
	imageStore(out_img, at, vec4(1.0 - shade / float(p.rays), lit, z, 1.0));
}

#[miss]
#version 460
#extension GL_EXT_ray_tracing : require
layout(location = 0) rayPayloadInEXT float met;
void main() {
	met = -1.0;
}

#[closest_hit]
#version 460
#extension GL_EXT_ray_tracing : require
layout(location = 0) rayPayloadInEXT float met;
void main() {
	met = gl_HitTEXT;
}

// Cloth drawn over the net of points worked out by core/cloth_sim.gd (world/outfit.gd): a smooth sheet
// through them, its own small folds where the net is gathered, a lining, and never a limb through it.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 net[208];
uniform int cols = 17;
uniform int rows = 12;
uniform bool closed = false;
uniform vec3 way_out[17];        // for each column, away from the body
uniform vec4 limb_a[12];         // where a limb starts, and how thick it is there
uniform vec4 limb_b[12];
uniform vec3 way_behind[17];     // and which way an arm pushes it
uniform int limbs = 0;
uniform int legs = 6;            // the first of them; the rest are arms
uniform vec4 part = vec4(0.0, 1.0, 0.0, 1.0);    // the part of the cloth this sheet covers: across, down
uniform float lift = 0.0;        // laid this far over the cloth (an apron, a hem)
uniform vec2 cut = vec2(0.05, 0.11);             // how wide the cloth is cut from column to column: top, hem
uniform vec2 metres = vec2(1.4, 1.1);            // its size, for the weave
uniform float thick = 0.005;
uniform float folds = 1.0;
uniform float gathers = 0.06;     // how much fuller than it hangs it was cut
uniform float scale = 1.0;

uniform vec3 dye : source_color = vec3(1.0);
uniform vec3 lining : source_color = vec3(1.0);
uniform float finer = 1.0;       // how much closer the stuff is woven than cloth
uniform float metal = 0.0;       // mail
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D weave_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying float inner;
varying float shade;

vec3 point(int r, int c) {
	if (closed) {
		c = (c + cols) % cols;
	}
	r = clamp(r, 0, rows - 1);
	// past an edge the net goes on as it was going
	if (c < 0) {
		return net[r * cols] * 2.0 - net[r * cols + 1];
	}
	if (c > cols - 1) {
		return net[r * cols + cols - 1] * 2.0 - net[r * cols + cols - 2];
	}
	return net[r * cols + c];
}

vec4 spline(float t) {
	return vec4(((2.0 - t) * t - 1.0) * t, (3.0 * t - 5.0) * t * t + 2.0, ((4.0 - 3.0 * t) * t + 1.0) * t, (t - 1.0) * t * t) * 0.5;
}

vec4 slope(float t) {
	return vec4((4.0 - 3.0 * t) * t - 1.0, (9.0 * t - 10.0) * t, (8.0 - 9.0 * t) * t + 1.0, (3.0 * t - 2.0) * t) * 0.5;
}

float round_end(vec3 q, vec3 way, float r) {
	if (dot(q, q) >= r * r) {
		return 0.0;
	}
	float m = -dot(q, way);
	vec3 near = q + way * m;
	float h = r * r - dot(near, near);
	return h <= 0.0 ? 0.0 : m + sqrt(h);
}

// (ClothUnder.off_limb, once more for every point that is drawn)
vec3 off_limbs(vec3 p, vec3 out_way, vec3 behind, float over, float free) {
	float far = 0.16 * scale;
	for (int l = 0; l < limbs; l++) {
		vec3 a = limb_a[l].xyz;
		vec3 u = limb_b[l].xyz - a;
		float len = max(length(u), 0.001);
		u /= len;
		vec3 way = behind;
		float much = l < legs ? 1.0 : free;      // (over the shoulders it lies as it was cut)
		if (much <= 0.0) {
			continue;
		}
		if (l < legs) {
			way = out_way + vec3(0.0, 0.35, 0.0);
			way -= u * dot(way, u);
			way = length(way) > 0.01 ? normalize(way) : vec3(0.0, 1.0, 0.0);
		}
		vec3 q = p - a;
		float f = dot(q, u);
		float slip = dot(way, u);
		vec3 side = q - u * f;
		vec3 go = way - u * slip;
		float steep = dot(go, go);
		float s = 0.0;
		float r = limb_b[l].w + over;
		bool at_end = true;
		bool far_end = slip > 0.0;
		if (steep > 0.01) {
			float mid = -dot(side, go) / steep;
			r = mix(limb_a[l].w, limb_b[l].w, clamp((f + mid * slip) / len, 0.0, 1.0)) + over;
			vec3 near = side + go * mid;
			float h = r * r - dot(near, near);
			if (h <= 0.0) {
				continue;
			}
			s = mid + sqrt(h / steep);
			float g = f + s * slip;
			at_end = g < 0.0 || g > len;
			far_end = far_end || g > len;
		}
		if (at_end && far_end && abs(slip) < 0.05) {      // round the knee
			vec3 d = p - limb_b[l].xyz;
			float away = length(d);
			float knee = limb_b[l].w + over;
			if (away < knee && away > 0.001) {
				p += d * (knee / away - 1.0);
			}
			continue;
		}
		if (at_end) {
			r = (far_end ? limb_b[l].w : limb_a[l].w) + over;
			s = round_end(p - (far_end ? limb_b[l].xyz : a), way, r);
		}
		if (s > 0.0 && s < far + r) {
			p += way * s * much;
		}
	}
	return p;
}

void vertex() {
	float across = mix(part.x, part.y, UV.x);
	float down = mix(part.z, part.w, UV.y);
	float cu = across * float(closed ? cols : cols - 1);
	float cv = down * float(rows - 1);
	int c = int(floor(cu));
	int r = int(min(floor(cv), float(rows - 2)));
	float fu = cu - float(c);
	float fv = cv - float(r);
	vec4 wu = spline(fu);
	vec4 wv = spline(fv);
	vec4 du = slope(fu);
	vec4 dv = slope(fv);
	vec3 p = vec3(0.0);
	vec3 pu = vec3(0.0);
	vec3 pv = vec3(0.0);
	for (int j = 0; j < 4; j++) {
		for (int i = 0; i < 4; i++) {
			vec3 q = point(r + j - 1, c + i - 1);
			p += q * wu[i] * wv[j];
			pu += q * du[i] * wv[j];
			pv += q * wu[i] * dv[j];
		}
	}
	vec3 n = normalize(cross(pv, pu));
	// Where it is gathered closer than it was cut it lies in folds.
	float wide = max(length(pu), 0.001);
	float full = mix(cut.x, cut.y, down);
	float spare = clamp(full / wide - 1.0, 0.0, 0.8) + gathers * down;
	float swing = across * float(cols) * 2.6 + 0.9 * sin(across * 23.0) + 0.5 * sin(down * 3.0 + across * 9.0);
	float deep = folds * full * 0.24 * sqrt(spare) * smoothstep(0.1, 0.4, down);
	float hill = sin(swing);
	p += n * deep * hill;
	vec3 tu = pu + n * deep * cos(swing) * 2.6;
	n = normalize(cross(pv, tu));
	shade = 1.0 - 0.28 * smoothstep(0.002, 0.03, deep) * (0.5 - 0.5 * hill);
	int c1 = closed ? c % cols : clamp(c, 0, cols - 1);
	int c2 = closed ? (c + 1) % cols : clamp(c + 1, 0, cols - 1);
	inner = UV2.x;
	float high = lift - thick * inner;
	p += n * high;
	p = off_limbs(p, normalize(mix(way_out[c1], way_out[c2], fu)), normalize(mix(way_behind[c1], way_behind[c2], fu)), high, smoothstep(2.0, 3.6, cv));
	VERTEX = p;
	NORMAL = inner > 0.5 ? -n : n;
	TANGENT = normalize(tu);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	UV = vec2(across * metres.x, down * metres.y) / 0.35 * finer;
}

void fragment() {
	vec3 colour = texture(weave, UV).rgb;
	ALBEDO = colour * (inner > 0.5 ? lining : dye) * shade;
	NORMAL_MAP = texture(weave_nor, UV).xyz;
	ROUGHNESS = texture(weave_rough, UV).g;
	SPECULAR = 0.3;
	METALLIC = metal;
	AO = mix(1.0, 0.75, inner);
}

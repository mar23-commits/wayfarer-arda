// The Loudwater in flood (world/ford_flight.gd): a sheet of white, churning water over the river,
// only upstream of the flood's front (front_along: how far down the river the front has come).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec2 origin;           // where the flood starts (upstream)
uniform vec2 down_dir;         // down the river
uniform float front_along = -1.0;
uniform float foam_band = 14.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float along = dot(wpos.xz - origin, down_dir);
	float behind = front_along - along;
	// The front stands up in a wall of water and falls behind it; the surface heaves.
	VERTEX.y += smoothstep(foam_band * 2.0, 0.0, behind) * step(0.0, behind) * 1.6 + sin(TIME * 3.0 + along * 0.4) * 0.25;
}

void fragment() {
	float along = dot(wpos.xz - origin, down_dir);
	float behind = front_along - along;
	if (behind < 0.0) {
		discard;
	}
	float foam = smoothstep(foam_band, 0.0, behind) + 0.35 + 0.25 * sin(wpos.x * 1.3 + TIME * 6.0) * sin(wpos.z * 1.1 - TIME * 5.0);
	ALBEDO = mix(vec3(0.42, 0.46, 0.44), vec3(0.95, 0.97, 1.0), clamp(foam, 0.0, 1.0));
	ROUGHNESS = 0.35;
	EMISSION = vec3(0.08) * clamp(foam, 0.0, 1.0);
}

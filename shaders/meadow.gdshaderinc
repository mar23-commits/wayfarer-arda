// The colour of open grass, shared by the ground (terrain.gdshader) and the blades on it
// (grass.gdshader), so that blades never stand out dark or bright against their own ground.

// The mean colour of the grass ground picture under its tint (linear light).
const vec3 MEADOW = vec3(0.118, 0.142, 0.043);

// How a meadow varies from place to place: `broad` and `fine` are two readings of the same noise
// (broad: a hillside, fine: a stone's throw), `straw` the share of the grass gone dry this season.
vec3 meadow_tone(float broad, float fine, float straw) {
	vec3 lush = vec3(0.74, 0.88, 0.80);
	vec3 thin = vec3(1.20, 1.08, 1.00);
	vec3 tone = mix(lush, thin, smoothstep(0.25, 0.75, broad * 0.6 + fine * 0.4));
	float dry = smoothstep(0.62 - straw * 0.45, 1.0 - straw * 0.35, fine * 0.65 + broad * 0.35);
	return mix(tone, vec3(1.62, 1.28, 1.25), dry * 0.75);
}

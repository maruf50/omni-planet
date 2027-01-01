// Shared flat "two-tone" look: every surface is either its lit or its shadow colour.

// What sunlight has to add on top of the shadow colour to reach the lit colour.
vec3 toon_light_part(vec3 lit, vec3 shade) {
	return max(lit - shade, vec3(0.0));
}

float toon_dither(vec2 pixel) {
	const float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 p = ivec2(pixel) % 4;
	return (bayer[p.y * 4 + p.x] + 0.5) / 16.0;
}

float toon_lit(float n_dot_l, float contrast) {
	return smoothstep(0.0, 0.04, n_dot_l) * mix(1.0, clamp(n_dot_l * 1.2, 0.0, 1.0), contrast);
}

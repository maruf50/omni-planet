shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, depth_draw_never;

// Flat-coloured sea: bands of colour by depth, foam at the edges and slow moving glints.

#include "res://shaders/toon.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 foam_color : source_color = vec3(0.97, 0.98, 0.93);
uniform vec3 shallow_color : source_color = vec3(0.56, 0.84, 0.79);
uniform vec3 middle_color : source_color = vec3(0.37, 0.72, 0.76);
uniform vec3 deep_color : source_color = vec3(0.27, 0.6, 0.71);
/// Depths in metres where each band ends.
uniform float foam_depth = 0.07;
uniform float shallow_depth = 0.45;
uniform float middle_depth = 1.15;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 surface = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 below = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(depth_texture, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
	float depth = surface.y - (INV_VIEW_MATRIX * vec4(below.xyz / below.w, 1.0)).y;
	vec2 p = surface.xz;
	float drift = noise(p * 0.7 + TIME * 0.15);
	depth += (drift - 0.5) * 0.25 * smoothstep(0.1, 0.5, depth);
	// The foam line slowly washes in and out.
	float wash = foam_depth * (1.0 + 0.6 * sin(TIME * 1.1 + drift * 5.0));
	vec3 color = depth < shallow_depth ? shallow_color : (depth < middle_depth ? middle_color : deep_color);
	float glint = noise(vec2(p.x - p.y, (p.x + p.y) * 4.5) * 0.7 + vec2(TIME * 0.25, TIME * 0.1));
	glint *= noise(p * 0.35 - TIME * 0.08);
	color = mix(color, mix(color, foam_color, 0.28), step(0.6, glint));
	color = depth < wash ? foam_color : color;
	vec3 shade = color * vec3(0.66, 0.76, 0.86);
	ALBEDO = toon_light_part(color, shade);
	EMISSION = shade;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_lit(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}

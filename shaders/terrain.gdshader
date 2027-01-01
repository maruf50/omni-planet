shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

// The flat two-tone look for the ground, with sand where the terrain's vertex colour says so.

#include "res://shaders/toon.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(0.72, 0.78, 0.46, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.37, 0.54, 0.4, 1.0);
uniform vec4 sand_lit : source_color = vec4(0.95, 0.87, 0.66, 1.0);
uniform vec4 sand_shadow : source_color = vec4(0.72, 0.65, 0.52, 1.0);
uniform float contrast : hint_range(0.0, 1.0) = 0.5;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Wavy, but crisp, where grass meets sand.
	float wobble = 0.12 * sin(place.x * 2.3 + sin(place.y * 1.7) * 1.5) + 0.1 * sin(place.y * 3.1);
	float sand = step(0.5, COLOR.r + wobble * step(0.02, COLOR.r));
	vec3 lit = mix(lit_color.rgb, sand_lit.rgb, sand);
	vec3 shade = mix(shadow_color.rgb, sand_shadow.rgb, sand);
	ALBEDO = toon_light_part(lit, shade);
	EMISSION = shade;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_lit(dot(NORMAL, LIGHT), contrast) * ATTENUATION * LIGHT_COLOR / PI;
}

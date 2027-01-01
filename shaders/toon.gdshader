shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

#include "res://shaders/toon.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shadow_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
/// Gives each triangle its own flat tone, for a chiselled low-poly look.
uniform bool faceted = false;
/// How much the lit side varies with its angle to the sun.
uniform float contrast : hint_range(0.0, 1.0) = 0.0;
/// 0 is solid, 1 is invisible. Set by VisualTools on things that hide the player.
uniform float fade : hint_range(0.0, 1.0) = 0.0;
/// Size of the see-through dots in screen pixels, matched to the pixel-art view.
uniform int fade_dot_size = 1;
/// How far the top of a plant leans in the wind, per metre of height.
uniform float sway = 0.0;

void vertex() {
	if (sway > 0.0) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float wind = sin(TIME * 1.6 + origin.x * 0.7 + origin.z * 0.5) + 0.4 * sin(TIME * 3.7 + origin.x * 2.0);
		vec3 lean = vec3(wind * sway * VERTEX.y, 0.0, 0.0);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(lean, 0.0)).xyz;
	}
}

void fragment() {
	if (fade > toon_dither(floor(FRAGCOORD.xy / float(fade_dot_size)))) {
		discard;
	}
	if (faceted) {
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = n.z < 0.0 ? -n : n;
	}
	ALBEDO = toon_light_part(lit_color.rgb, shadow_color.rgb);
	EMISSION = shadow_color.rgb;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_lit(dot(NORMAL, LIGHT), contrast) * ATTENUATION * LIGHT_COLOR / PI;
}

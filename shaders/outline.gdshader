shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Soft toon outlines over the whole view, found from how far away things are.
// Lines sit just inside each shape and darken its own colour, strongest where there is
// a big gap behind it and fading to nothing where surfaces meet gently.
// Folds and corners within a shape get no line, so the mesh itself never shows.
// Works in whole art pixels, so the lines match pixel_view.gdshader.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
/// Size of one art pixel, in screen pixels. Set by pixel_view.gd.
uniform float cell = 3.0;
/// 0 is off, 1 is the full line colour. Set by pixel_view.gd.
uniform float strength = 0.5;
/// What the colour underneath is multiplied by.
uniform vec3 line_tint : source_color = vec3(0.42, 0.33, 0.42);
/// Gap in metres where a line starts to show, and where it is strongest.
/// Starts above the height of flowers and grass, which would only look muddy.
uniform float gap_start = 0.4;
uniform float gap_full = 1.0;
/// How much a line spreads into the pixels beside it.
uniform float softness = 0.3;
/// In first person, lines fade out between these distances.
uniform float fade_start = 14.0;
uniform float fade_end = 40.0;

void vertex() {
	// Cover the screen, whichever camera is in use.
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

/// Distance in front of the camera.
float distance_at(vec2 index, vec2 screen_pixel_size, mat4 inv_projection) {
	vec2 uv = (index + 0.5) * cell * screen_pixel_size;
	float depth = texture(depth_texture, uv).r;
	vec4 view = inv_projection * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
	return -view.z / view.w;
}

/// How far the surface falls away beside a pixel. Flat surfaces give 0 at any angle.
float gap(float before, float here, float after, bool perspective) {
	// Skip anything one pixel wide: grass, and the dots of see-through objects.
	if (min(before, after) - here > 0.05) {
		return 0.0;
	}
	if (perspective) {
		return (2.0 / here - 1.0 / before - 1.0 / after) * here * here;
	}
	return before + after - 2.0 * here;
}

float line_at(vec2 index, vec2 screen_pixel_size, mat4 projection, mat4 inv_projection) {
	bool perspective = projection[3][3] < 0.5;
	float here = distance_at(index, screen_pixel_size, inv_projection);
	float left = distance_at(index - vec2(1.0, 0.0), screen_pixel_size, inv_projection);
	float right = distance_at(index + vec2(1.0, 0.0), screen_pixel_size, inv_projection);
	float above = distance_at(index - vec2(0.0, 1.0), screen_pixel_size, inv_projection);
	float below = distance_at(index + vec2(0.0, 1.0), screen_pixel_size, inv_projection);
	float widest = max(gap(left, here, right, perspective), gap(above, here, below, perspective));
	float line = smoothstep(gap_start, gap_full, widest);
	return perspective ? line * (1.0 - smoothstep(fade_start, fade_end, here)) : line;
}

void fragment() {
	vec2 pixel_size = 1.0 / VIEWPORT_SIZE;
	vec2 index = floor(SCREEN_UV * VIEWPORT_SIZE / cell);
	float line = line_at(index, pixel_size, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	float beside = 0.0;
	beside = max(beside, line_at(index + vec2(1.0, 0.0), pixel_size, PROJECTION_MATRIX, INV_PROJECTION_MATRIX));
	beside = max(beside, line_at(index - vec2(1.0, 0.0), pixel_size, PROJECTION_MATRIX, INV_PROJECTION_MATRIX));
	beside = max(beside, line_at(index + vec2(0.0, 1.0), pixel_size, PROJECTION_MATRIX, INV_PROJECTION_MATRIX));
	beside = max(beside, line_at(index - vec2(0.0, 1.0), pixel_size, PROJECTION_MATRIX, INV_PROJECTION_MATRIX));
	ALBEDO = mix(vec3(1.0), line_tint, max(line, beside * softness) * strength);
}

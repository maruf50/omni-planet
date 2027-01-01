shader_type canvas_item;
render_mode unshaded;

// Redraws the 3D view as large square pixels, then blurs the top and bottom of the
// picture like a close-up photo, so the world looks like a tiny model. The blur works
// on whole pixels, which keeps the pixel-art look intact everywhere.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
/// Size of one art pixel, in screen pixels. Set by pixel_view.gd.
uniform float cell = 3.0;
/// Blur width at the very top and bottom, in art pixels.
uniform float blur = 2.5;
/// Half-height of the sharp band in the middle, where 0.5 is the whole screen.
uniform float focus : hint_range(0.0, 0.5) = 0.2;
uniform vec3 tint = vec3(1.0);
/// How much very bright things, such as fireflies and stars, ignore the tint.
uniform float keep_glow = 0.0;

vec3 art_pixel(vec2 index, vec2 screen_pixel_size) {
	return texture(screen, (floor(index) + 0.5) * cell * screen_pixel_size).rgb;
}

void fragment() {
	vec2 index = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / cell);
	float row = (index.y + 0.5) * cell * SCREEN_PIXEL_SIZE.y;
	float amount = blur * smoothstep(focus, 0.55, abs(row - 0.5));
	vec3 total = vec3(0.0);
	float weights = 0.0;
	if (amount < 0.3) {
		total = art_pixel(index, SCREEN_PIXEL_SIZE);
		weights = 1.0;
	} else {
		for (int y = -3; y <= 3; y++) {
			for (int x = -3; x <= 3; x++) {
				vec2 offset = vec2(float(x), float(y));
				float weight = exp(-dot(offset, offset) / (amount * amount));
				total += art_pixel(index + offset, SCREEN_PIXEL_SIZE) * weight;
				weights += weight;
			}
		}
	}
	vec3 color = total / weights;
	float glow = smoothstep(0.85, 1.0, min(color.r, color.g)) * keep_glow;
	COLOR = vec4(color * mix(tint, vec3(1.0), glow), 1.0);
}

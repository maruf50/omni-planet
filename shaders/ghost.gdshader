shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;

uniform vec4 color : source_color = vec4(0.5, 1.0, 0.5, 0.6);

void fragment() {
	// A little shading keeps the shape readable.
	ALBEDO = color.rgb * mix(0.65, 1.0, clamp(NORMAL.y, 0.0, 1.0));
	ALPHA = color.a;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

// Small glowing dots that drift about and slowly blink. Each one's random numbers
// arrive in its instance data: two for timing, one for speed and one for size.

uniform vec3 color : source_color = vec3(1.0, 1.0, 0.45);
/// Half-width of the glow in metres.
uniform float glow_size = 0.24;
/// How far each one drifts, in metres.
uniform float wander = 0.7;
/// 0 by day, 1 at night. Set by DayCycle.
uniform float night = 0.0;

varying float blink;

void vertex() {
	vec4 random = INSTANCE_CUSTOM;
	float t = TIME * mix(0.25, 0.5, random.z) + random.x * 100.0;
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	centre += vec3(sin(t * 1.3) + 0.4 * sin(t * 3.1), 0.35 * sin(t * 1.9), cos(t * 1.1) + 0.4 * cos(t * 2.7)) * wander;
	blink = smoothstep(-0.5, 0.5, sin(TIME * mix(0.9, 1.7, random.z) + random.y * 6.28)) * night;
	float size = glow_size * mix(0.8, 1.2, random.w) * step(0.01, blink);
	// Always faces the camera.
	VERTEX = (VIEW_MATRIX * vec4(centre, 1.0)).xyz + vec3(VERTEX.xy * 2.0 * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// Three flat rings suit the pixel art better than a smooth fade.
	float edge = length(UV - 0.5) * 2.0;
	float glow = 0.1 * step(edge, 1.0) + 0.16 * step(edge, 0.62) + step(edge, 0.3);
	ALBEDO = color;
	ALPHA = min(glow, 1.0) * blink;
}

shader_type sky;

// A soft gradient with chunky clouds by day and stars by night. Seen in first person.

uniform vec3 top_color : source_color = vec3(0.45, 0.72, 0.88);
uniform vec3 horizon_color : source_color = vec3(0.84, 0.93, 0.9);
uniform vec3 ground_color : source_color = vec3(0.72, 0.78, 0.46);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.99, 0.95);
/// 0 by day, 1 at night. Set by DayCycle.
uniform float night = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon_color, top_color, smoothstep(0.0, 0.6, up));
	color = mix(color, color * vec3(0.3, 0.36, 0.55), night);
	if (up > 0.03) {
		vec2 p = EYEDIR.xz / (up + 0.25);
		float shape = noise(p * 2.2) * 0.65 + noise(p * 5.5) * 0.35;
		float cloud = step(0.58, shape) * smoothstep(0.03, 0.12, up);
		color = mix(color, mix(cloud_color, vec3(0.3, 0.36, 0.5), night), cloud * 0.9);
		vec2 grid = EYEDIR.xz / (up + 0.4) * 26.0;
		float star = step(0.975, hash(floor(grid))) * step(length(fract(grid) - 0.5), 0.16);
		color = mix(color, vec3(1.0, 0.98, 0.85), star * night * (1.0 - cloud));
	}
	// Blend at the horizon, so the far edge of the sea doesn't show a line.
	vec3 ground = mix(horizon_color, ground_color, smoothstep(0.02, 0.1, -up));
	COLOR = up < 0.0 ? mix(ground, ground * vec3(0.3, 0.36, 0.55), night) : color;
}

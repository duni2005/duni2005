shader_type canvas_item;
render_mode blend_add;
// Main menu light, added over the painting (drawn as one rect covering it, UV 0..1):
// a warm sunlight wash from the upper right with soft god rays drifting through it, and the
// mango's radiance: a hot core, a breathing bloom, a slowly turning corona of soft rays and a
// twinkling lens streak.
uniform vec2 view = vec2(941.0, 1672.0);
uniform vec2 sun = vec2(575.0, 643.0);
uniform vec2 source = vec2(1080.0, -260.0);
uniform float on = 1.0;

float rays(float a, float t) {
	return 0.5 + 0.25 * sin(a * 23.0 + t * 0.21) + 0.15 * sin(a * 41.0 - t * 0.33 + 1.7) + 0.1 * sin(a * 67.0 + t * 0.5 + 4.1);
}
void fragment() {
	vec2 p = UV * view;
	float t = TIME;
	// Sunlight from the upper right: a broad warm wash and soft shifting shafts.
	vec2 fs = p - source;
	float dist = length(fs);
	float fall = exp(-dist / 900.0);
	float shafts = pow(clamp(rays(atan(fs.y, fs.x), t), 0.0, 1.0), 3.0);
	float ground = 1.0 - smoothstep(900.0, 1500.0, p.y) * 0.6;
	vec3 col = vec3(1.0, 0.93, 0.78) * (fall * 0.08 + shafts * fall * 0.13) * ground;
	// The mango.
	vec2 m = p - sun;
	float d = length(m);
	float breathe = 0.5 + 0.5 * sin(t * 1.6);
	float twinkle = 0.6 + 0.4 * sin(t * 2.7) * sin(t * 1.3 + 0.8);
	float core = exp(-(d - 24.0) * (d - 24.0) / 120.0) * 0.1;
	float bloom = exp(-d / (55.0 + 12.0 * breathe)) * (0.1 + 0.04 * breathe);
	float wide = exp(-d / 200.0) * 0.06;
	float a = atan(m.y, m.x);
	float corona = pow(0.5 + 0.5 * cos(a * 8.0 + t * 0.15), 6.0) * 0.6 + pow(0.5 + 0.5 * cos(a * 13.0 - t * 0.22 + 1.0), 10.0) * 0.4;
	corona *= exp(-d / (110.0 + 30.0 * breathe)) * smoothstep(20.0, 45.0, d) * 0.22;
	float streak = exp(-abs(m.y) / 2.5) * exp(-abs(m.x) / (150.0 + 60.0 * twinkle)) * 0.2 * twinkle
		+ exp(-abs(m.x) / 2.5) * exp(-abs(m.y) / (70.0 + 30.0 * twinkle)) * 0.12 * twinkle;
	// The fruit itself stays clear: the light rings it.
	float clear = smoothstep(12.0, 34.0, d);
	core *= clear;bloom *= mix(0.25, 1.0, clear);streak *= clear;
	col += vec3(1.0, 0.97, 0.85) * core;
	col += vec3(1.0, 0.85, 0.45) * (bloom + corona);
	col += vec3(1.0, 0.9, 0.62) * wide;
	col += vec3(1.0, 0.98, 0.9) * streak;
	COLOR = vec4(col * on, 1.0);
}

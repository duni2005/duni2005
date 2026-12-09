shader_type canvas_item;
render_mode unshaded, blend_mix;
// 군단강림: darkness first sucks inward, then bursts as a spiked star of black smoke with
// crimson-magenta veins and a burning rim.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform vec4 vein : source_color = vec4(1.0, .25, .65, 1.0);
uniform vec4 rim : source_color = vec4(.85, .45, 1.0, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float t = clamp(progress, 0.0, 1.0);
	float a = atan(p.y, p.x);
	float n = texture(noise_tex, vec2(a / TAU * 3.0 + seed, r * .7 - clock * .5)).r;
	float n2 = texture(noise_tex, vec2(a / TAU * 7.0 - seed, r * 1.8 - clock * 1.1)).r;
	// Implosion (t < .2): a dark ring closing in.
	float pull = smoothstep(.2, 0.0, t);
	float ring_in = exp(-pow((r - mix(.15, .9, pull)) / .07, 2.0)) * pull;
	// Burst: a spiked shadow star.
	float b = smoothstep(.15, .9, t);
	float spikes = pow(abs(sin(a * 5.0 + seed + n * 1.5)), 6.0) * .35 + pow(abs(sin(a * 9.0 - seed * 1.3)), 10.0) * .2;
	float front = (1.0 - pow(1.0 - b, 3.0)) * (.62 + spikes + (n - .5) * .15);
	float inside = smoothstep(front + .03, front - .1, r) * step(.15, t);
	float smoke = inside * (.65 + .35 * n2) * (1.0 - smoothstep(.6, 1.0, t));
	float edge = exp(-pow((r - front) / .045, 2.0)) * step(.15, t) * (1.0 - t);
	float veins = pow(max(0.0, sin(a * 13.0 + n * 7.0 + seed)), 26.0) * inside * smoothstep(.08, .3, r) * (1.0 - t) * 1.6;
	float eye = exp(-r * r * 40.0) * smoothstep(.1, .25, t) * (1.0 - t);
	vec3 col = vec3(.03, .0, .05);
	col = mix(col, rim.rgb, clamp(edge * 1.3, 0.0, 1.0));
	col = mix(col, vein.rgb, clamp(veins + eye, 0.0, 1.0));
	col = mix(col, vec3(.06, 0.0, .08), ring_in * .8);
	float alpha = max(max(smoke * .9, ring_in * .85), max(edge, max(veins, eye)));
	COLOR = vec4(col, clamp(alpha, 0.0, .95));
}

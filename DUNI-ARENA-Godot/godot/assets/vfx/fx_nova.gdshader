shader_type canvas_item;
render_mode unshaded, blend_mix;
// 태초의 폭발: a white-hot flash, then a ragged shell of abyssal energy tearing outward with a
// glowing edge, dark smoke behind it and light cracking through.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform vec3 dark_tint = vec3(.06, .02, .16);
uniform vec3 shell_a = vec3(.38, .2, .85);
uniform vec3 shell_b = vec3(.55, .9, 1.0);
uniform vec3 edge_tint = vec3(.95, .93, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float t = clamp(progress, 0.0, 1.0);
	float front = (1.0 - pow(1.0 - t, 3.0)) * .92;
	float n = texture(noise_tex, vec2(a / TAU * 2.0 + seed, r * .6 - clock * .6)).r;
	float n2 = texture(noise_tex, vec2(a / TAU * 6.0 - seed, r * 1.4 - t * 2.0)).r;
	float rag = (n - .5) * .16;
	float w = mix(.16, .05, t);
	float shell = exp(-pow((r - front + rag) / w, 2.0));
	float edge = exp(-pow((r - front + rag + w * .4) / (w * .3), 2.0));
	float inside = smoothstep(front + .04, front * .2, r + rag);
	float smoke = inside * smoothstep(.25, .8, n2) * (1.0 - t) * .75;
	float cracks = pow(max(0.0, sin(a * 11.0 + n * 9.0 + seed)), 22.0) * inside * pow(1.0 - t, 1.3);
	float flash = exp(-r * r * 16.0) * pow(1.0 - t, 4.0);
	vec3 dark = dark_tint;
	vec3 shellc = mix(shell_a, shell_b, n2);
	vec3 col = dark;
	col = mix(col, shellc, clamp(shell * 1.2, 0.0, 1.0));
	col = mix(col, edge_tint, clamp(edge * .9 + cracks + flash, 0.0, 1.0));
	float alpha = max(max(shell * (1.0 - t * .6), smoke), max(edge, max(cracks, flash)));
	alpha *= 1.0 - smoothstep(.75, 1.0, t);
	COLOR = vec4(col, clamp(alpha, 0.0, .95));
}

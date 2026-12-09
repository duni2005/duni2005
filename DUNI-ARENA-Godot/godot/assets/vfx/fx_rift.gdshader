shader_type canvas_item;
render_mode unshaded, blend_mix;
// 군주의 손아귀 / 파멸의 군단: a crack of darkness opens and black tendrils, rimmed with violet
// fire, lash up out of it and curl before sinking back.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform vec4 rim : source_color = vec4(.8, .45, 1.0, 1.0);
void fragment() {
	float t = clamp(progress, 0.0, 1.0);
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float rise = sin(min(1.0, t * 1.6) * 1.5708) * (1.0 - smoothstep(.65, 1.0, t) * .7);
	float body = 0.0;
	float edge = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float h = rise * (.55 + .45 * fract(sin(fi * 12.9 + seed) * 43.7));
		float base = (fi - 2.0) * .32;
		float curl = sin(y * 6.0 + clock * 4.0 + fi * 1.7 + seed) * .13 * y - sign(base) * y * y * .35;
		float d = abs(x - base - curl);
		float w = .1 * (1.0 - y / max(h, .01)) + .008;
		float m = smoothstep(w, w * .55, d) * step(y, h);
		body = max(body, m);
		edge = max(edge, smoothstep(w * 1.3, w, d) * step(y, h) * (1.0 - m));
	}
	float n = texture(noise_tex, vec2(x * .8 + seed, y * 1.2 - clock * 1.5)).r;
	vec2 c = vec2(x * .9, (y - .07) * 6.0);
	float crack = smoothstep(.75, .4, length(c)) * smoothstep(0.0, .1, t) * (1.0 - smoothstep(.7, 1.0, t));
	float crack_rim = exp(-pow((length(c) - .6) / .12, 2.0)) * crack * 1.5;
	vec3 col = mix(vec3(.04, .0, .07), vec3(.12, .02, .2), n);
	col = mix(col, rim.rgb, clamp(edge * 1.2 + crack_rim, 0.0, 1.0));
	float alpha = max(body * .95, max(edge * .9, max(crack * .85, crack_rim)));
	COLOR = vec4(col, clamp(alpha, 0.0, .95));
}

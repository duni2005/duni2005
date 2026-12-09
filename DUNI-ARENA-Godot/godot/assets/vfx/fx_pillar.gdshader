shader_type canvas_item;
render_mode unshaded, blend_add;
// A column of energy bursting up from the ground (솟아나는 마나, 군주의 손아귀, 소환): a bright core
// that shoots up and thins out, noisy streaks rushing upward and a glowing ring at its foot.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(.6, .5, 1.0, 1.0);
uniform vec4 core : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	float t = clamp(progress, 0.0, 1.0);
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float rise = 1.0 - pow(1.0 - min(1.0, t * 3.0), 2.0);
	float top = rise * (1.0 - t * .25);
	float width = mix(.8, .38, y) * (1.0 - t * .4);
	float body = exp(-pow(x / max(.02, width), 2.0)) * smoothstep(top, top - .25, y);
	float n = texture(noise_tex, vec2(x * .7 + seed, y * .9 - clock * 2.2)).r;
	float streak = pow(texture(noise_tex, vec2(x * 2.5 + seed * 1.7, y * .35 - clock * 3.0)).r, 3.0) * 1.6;
	float foot = smoothstep(0.0, .1, y);
	float halo = exp(-pow(x / max(.02, width * 1.6), 2.0)) * smoothstep(top, top - .5, y) * foot * .45;
	float column = body * foot * (.55 + .8 * n + streak) + halo;
	float beam = exp(-pow(x / max(.01, width * .3), 2.0)) * smoothstep(top, top - .4, y) * foot;
	vec2 b = vec2(x, (y - .12) * 4.0);
	float ring = exp(-pow((length(b) - .55 - t * .4) / .12, 2.0)) * (1.0 - t);
	float fade = 1.0 - smoothstep(.55, 1.0, t);
	vec3 col = tint.rgb * (column + ring * 1.2) + core.rgb * beam * 1.3;
	float a = clamp((column + beam + ring) * fade, 0.0, 1.0);
	COLOR = vec4(col * fade, a);
}

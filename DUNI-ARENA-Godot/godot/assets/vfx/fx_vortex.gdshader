shader_type canvas_item;
render_mode unshaded, blend_mix;
// 잔혹한 바람: a storm wheel - spiral bands of wind and snow whirling and closing in on the centre,
// a pale eye and a ragged rim that tears away as it ends.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform vec4 deep : source_color = vec4(.10, .22, .38, 1.0);
uniform vec4 band : source_color = vec4(.62, .86, 1.0, 1.0);
uniform vec4 snow : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float t = clamp(progress, 0.0, 1.0);
	float a = atan(p.y, p.x);
	float spin = clock * 4.0 + t * 9.0;
	float squeeze = mix(1.0, .55, t);
	float rr = r / squeeze;
	float n = texture(noise_tex, vec2(a / TAU * 2.0 + seed, rr * .8 - clock * .9)).r;
	float arms = .5 + .5 * sin(a * 4.0 + log(max(rr, .03)) * 7.0 + spin + n * 3.0);
	float bands = smoothstep(.55, .95, arms) * smoothstep(1.05, .2, rr);
	float flakes = pow(texture(noise_tex, vec2(a / TAU * 11.0 + spin * .25 + seed, rr * 3.0 - clock * 1.6)).r, 6.0) * 3.0 * smoothstep(1.0, .3, rr);
	float eye = exp(-rr * rr * 12.0);
	float rim = exp(-pow((rr - .92 + (n - .5) * .15) / .08, 2.0));
	float body = smoothstep(1.0, .6, rr) * .62;
	vec3 col = deep.rgb;
	col = mix(col, band.rgb, clamp(bands * 1.1 + rim * .6, 0.0, 1.0));
	col = mix(col, snow.rgb, clamp(flakes + eye * .7, 0.0, 1.0));
	float alpha = max(body, max(bands * .85, max(rim * .7, max(flakes, eye * .6))));
	float fade = smoothstep(0.0, .08, t) * (1.0 - smoothstep(.7, 1.0, t));
	COLOR = vec4(col, clamp(alpha * fade, 0.0, .92));
}

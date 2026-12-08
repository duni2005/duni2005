shader_type canvas_item;
render_mode unshaded;
// 끝없는 심연: a whirlpool that twists the floor under it, darkens toward a deep core and carries
// foam and glowing currents round. `power` (0-1) is 태초의 폭발 gathering: faster, brighter.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float clock = 0.0;
uniform float power = 0.0;
uniform float seed = 0.0;
uniform float radius_px = 100.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float spin = clock * (.55 + power * 1.9);
	float twist = pow(1.0 - r, 1.6) * (3.0 + power * 3.5);
	float sa = a + twist + spin;
	vec2 bent = vec2(cos(a + twist * .55), sin(a + twist * .55)) * r;
	vec3 ground = texture(screen_tex, SCREEN_UV + (bent - p) * radius_px * SCREEN_PIXEL_SIZE * .9).rgb;
	float n1 = texture(noise_tex, vec2(sa / TAU * 2.0 + seed, r * .9 - clock * .22)).r;
	float n2 = texture(noise_tex, vec2(sa / TAU * 4.0 - seed, r * 2.2 - clock * .55)).r;
	float depth = 1.0 - r;
	vec3 shallow = vec3(.06, .32, .46);
	vec3 deep = vec3(.015, .02, .09);
	vec3 water = mix(shallow, deep, smoothstep(.05, .75, depth));
	vec3 col = mix(ground, water, clamp(.28 + depth * .95, 0.0, .96));
	float bands = pow(max(0.0, sin(sa * 3.0 + r * 9.0 + n1 * 5.0)), 2.5);
	col += vec3(.18, .5, .78) * bands * smoothstep(.08, .55, r) * (.35 + power * .55);
	float foam = smoothstep(.58, .82, n2) * pow(max(0.0, sin(sa * 6.0 + r * 15.0 + n1 * 3.0)), 4.0);
	col += vec3(.82, .95, 1.0) * foam * smoothstep(.18, .9, r) * (.55 + power * .35);
	float caustic = pow(texture(noise_tex, p * .9 + vec2(clock * .05, -clock * .04)).r, 6.0) * 2.5;
	col += vec3(.4, .8, 1.0) * caustic * smoothstep(.95, .45, r) * smoothstep(.15, .5, r) * .35;
	float core = exp(-r * r * 14.0);
	col = mix(col, vec3(.01, .0, .04), core * (.7 - power * .4));
	col += vec3(.62, .45, 1.0) * core * power * 1.4;
	float rim = exp(-pow((r - .955) / .04, 2.0)) * (.55 + .45 * n2);
	col += vec3(.55, .85, 1.0) * rim * (.45 + power * .7 + power * .3 * sin(clock * 10.0));
	float alpha = smoothstep(1.0, .84, r) + rim * .6;
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}

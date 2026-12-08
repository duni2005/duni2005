shader_type canvas_item;
render_mode unshaded, blend_add;
// 여명: the light the sword leaves as it whirls - a sweeping crescent that is white-hot at the
// blade, streaked gold behind it and frayed at its tail.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float head = 0.0;
uniform float sweep = 3.0;
uniform float fade = 1.0;
uniform float clock = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float d = mod(head - a, TAU);
	float trail = clamp(1.0 - d / sweep, 0.0, 1.0);
	if (trail <= 0.0) discard;
	float n = texture(noise_tex, vec2(d * .35 + clock * .4, r * 3.0)).r;
	float fray = smoothstep(.0, .55, trail - (1.0 - n) * .35);
	float width = .1 + .2 * trail;
	float band = exp(-pow((r - .74) / width, 2.0));
	float edge = exp(-pow((r - .9 + (1.0 - trail) * .05) / .022, 2.0)) * pow(trail, 1.5);
	float streak = pow(texture(noise_tex, vec2(d * 1.6, r * 9.0)).r, 3.0) * 1.8;
	float tipglow = exp(-d * d * 14.0) * smoothstep(.35, .85, r) * 1.3;
	float light = (band * (.6 + streak * .7) * fray * pow(trail, 1.1) + edge * 2.0 + tipglow * .9) * fade * 1.3;
	vec3 gold = vec3(1.0, .74, .26);
	vec3 col = mix(gold, vec3(1.0, .98, .9), clamp(edge * 1.5 + tipglow + trail * .5, 0.0, 1.0));
	COLOR = vec4(col * light, clamp(light, 0.0, 1.0));
}

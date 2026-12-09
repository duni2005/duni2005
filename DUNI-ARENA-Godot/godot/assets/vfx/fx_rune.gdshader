shader_type canvas_item;
render_mode unshaded, blend_mix;
// 마나 가디언: a soft magic circle - a glowing outer ring that draws itself round, a thin inner
// ring, four turning diamond marks between them and a gentle wash of light inside - that flares
// and fades.
uniform float progress = 0.0;
uniform float clock = 0.0;
uniform vec4 tint : source_color = vec4(.55, .5, 1.0, 1.0);
uniform vec4 glow : source_color = vec4(.6, .95, 1.0, 1.0);
float line(float d, float w) { return exp(-pow(d / w, 2.0)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float t = clamp(progress, 0.0, 1.0);
	float a = atan(p.y, p.x);
	float sweep = smoothstep(0.0, .04, smoothstep(0.0, .3, t) - fract((a + 3.14159) / TAU));
	float spin = clock * .8;
	float outer = (line(r - .86, .028) * .75 + line(r - .86, .1) * .3) * sweep;
	float inner = line(r - .6, .016) * .6 * smoothstep(.1, .35, t);
	float sector = fract((a + spin) / TAU * 4.0);
	vec2 gp = vec2((sector - .5) * 5.0, (r - .73) / .09);
	float mark = smoothstep(.75, .5, abs(gp.x) + abs(gp.y)) * smoothstep(.15, .4, t);
	float wash = smoothstep(.9, .0, r) * .22;
	float core = exp(-r * r * 18.0) * (1.0 - t) * .9;
	float flare = 1.0 + .8 * exp(-pow((t - .35) / .12, 2.0));
	float fade = 1.0 - smoothstep(.6, 1.0, t);
	float lines = clamp((outer + inner) * flare, 0.0, 1.0);
	vec3 col = mix(tint.rgb, vec3(1.0), lines * .35);
	col = mix(col, glow.rgb, clamp(mark + core, 0.0, 1.0));
	float al = clamp(lines * .9 + wash * .8 + mark + core, 0.0, 1.0) * fade;
	COLOR = vec4(col, al);
}

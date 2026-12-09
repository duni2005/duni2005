shader_type canvas_item;
render_mode unshaded, blend_mix;
// 마나 가디언: a glowing magic circle - an outer ring with a soft halo that draws itself round,
// a band of rune ticks, four turning diamonds with dots between, an inner ring, a faint hexagram
// turning the other way and a bright core - that flares and fades.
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
	float show = smoothstep(.1, .35, t);
	float spin = clock * .8;
	float outer = (line(r - .88, .025) + line(r - .78, .015) * .8) * sweep;
	float halo = line(r - .88, .12) * .5 * sweep;
	float ticks = step(.6, fract((a + spin) / TAU * 16.0)) * step(.8, r) * step(r, .86) * .7 * show;
	float sector = fract((a + spin) / TAU * 4.0);
	vec2 gp = vec2((sector - .5) * 5.0, (r - .66) / .08);
	float mark = smoothstep(.75, .5, abs(gp.x) + abs(gp.y)) * show;
	float dsec = fract((a + spin) / TAU * 4.0 + .5);
	float dots = smoothstep(.25, .1, length(vec2((dsec - .5) * 4.2, (r - .66) / .06))) * show;
	float inner = line(r - .54, .016) * show;
	float hex = 0.0;
	for (int k = 0; k < 6; k++) {
		float th = -spin * .7 + float(k) * 1.0472;
		hex += line(dot(p, vec2(cos(th), sin(th))) - .27, .012);
	}
	hex *= step(r, .54) * .55 * show;
	float wash = smoothstep(.95, .0, r) * .3;
	float core = exp(-r * r * 14.0) * (1.0 - t * .7);
	float flare = 1.0 + .8 * exp(-pow((t - .35) / .12, 2.0));
	float fade = 1.0 - smoothstep(.6, 1.0, t);
	float lines = clamp((outer + ticks + inner + hex) * flare, 0.0, 1.0);
	vec3 col = mix(tint.rgb, vec3(1.0), lines * .45);
	col = mix(col, glow.rgb, clamp(mark + dots + core + halo * .5, 0.0, 1.0));
	float al = clamp(lines * .95 + halo + wash + mark + dots + core * .8, 0.0, 1.0) * fade;
	COLOR = vec4(col, al);
}

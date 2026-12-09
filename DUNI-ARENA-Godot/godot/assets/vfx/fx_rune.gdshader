shader_type canvas_item;
render_mode unshaded, blend_add;
// 마나 가디언: a turning magic circle - two rune rings with ticks and glyph marks, a hexagram
// inside and a bright flash at the centre - that draws itself in, flares and fades.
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
	float draw_in = smoothstep(0.0, .3, t);
	float spin = clock * .9;
	// The circle draws itself round: only the swept part shows at first.
	float sweep = fract((a + 3.14159) / TAU) < draw_in ? 1.0 : 0.0;
	float rings = (line(r - .94, .018) + line(r - .80, .012) + line(r - .52, .012)) * sweep;
	float ticks = step(.55, fract((a + spin) / TAU * 36.0)) * step(.82, r) * step(r, .92) * .55 * sweep;
	float sector = fract((a - spin * 1.4) / TAU * 8.0);
	vec2 gp = vec2((sector - .5) * 4.0, (r - .66) / .07);
	float glyph = (line(abs(gp.x) + abs(gp.y) - .55, .12) + line(length(gp) - .18, .1)) * sweep;
	float hex = 0.0;
	float rot = -spin * .6;
	for (int k = 0; k < 6; k++) {
		float th = rot + float(k) * 1.0472;
		hex += line(dot(p, vec2(cos(th), sin(th))) - .26, .012);
	}
	hex *= step(r, .52) * smoothstep(.15, .4, t);
	float core = exp(-r * r * 30.0) * (1.0 - t) * 1.5;
	float pulse = .75 + .25 * sin(clock * 9.0);
	float fade = 1.0 - smoothstep(.65, 1.0, t);
	float flare = 1.0 + 1.2 * exp(-pow((t - .35) / .1, 2.0));
	vec3 col = tint.rgb * (rings + ticks + hex) * flare * pulse + glow.rgb * (glyph * .9 + core);
	float al = clamp((rings + ticks + hex + glyph + core) * fade, 0.0, 1.0);
	COLOR = vec4(col * fade, al);
}

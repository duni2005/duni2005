shader_type canvas_item;
render_mode unshaded, blend_mix;
// 특이점 블랙홀: the field bends round it (lensing), a tilted accretion disk of white-violet fire
// spins round a pitch-black core with a bright photon ring, and spiral streams fall in.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;
// 1 → 0 after the hole grows: the disk, the rings and a bloom flare up.
uniform float flare = 0.0;
const float CORE = .2;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	vec2 dir = p / max(r, .001);
	float a = atan(p.y, p.x);
	// Gravitational lensing: what lies behind is pulled outward round the core.
	float bend = .045 * power * smoothstep(1.0, .22, r) * (CORE / max(r, CORE));
	vec3 behind = texture(screen_tex, SCREEN_UV - dir * bend).rgb;
	behind *= mix(1.0, .45, smoothstep(1.0, .3, r));
	// Spiral streams falling in.
	float n = texture(noise_tex, vec2(a / TAU * 3.0 + seed, r * .7 - clock * .6)).r;
	float arms = .5 + .5 * sin(a * 3.0 + log(max(r, .05)) * 9.0 + clock * 3.2 + n * 2.5);
	float stream = smoothstep(.7, 1.0, arms) * smoothstep(1.0, .35, r) * smoothstep(CORE, CORE + .2, r);
	// Accretion disk, tilted: an ellipse round the core.
	vec2 q = vec2(p.x, p.y / .34);
	float d = length(q);
	float da = atan(q.y, q.x);
	float swirl = texture(noise_tex, vec2(da / TAU * 4.0 - clock * .55 + seed, d * 1.6 - clock * .2)).r;
	float band = smoothstep(CORE + .02, CORE + .1, d) * smoothstep(.95, .45, d);
	float disk = band * (.45 + .9 * swirl);
	disk *= 1.0 + .7 * clamp(-p.x * 1.4, -.6, 1.0); // the side turning toward us burns brighter
	// The back half of the disk hides behind the core; the front half passes over it.
	float behind_core = step(p.y, 0.0) * step(r, CORE);
	disk *= 1.0 - behind_core;
	disk *= 1.0 + .9 * flare;
	// Photon ring and the lensed glow of the disk above the core.
	float ring = exp(-pow((r - CORE - .025) / .018, 2.0));
	float halo = exp(-pow((r - CORE - .07) / (.06 + .05 * flare), 2.0)) * (.5 + .5 * smoothstep(.1, -.4, p.y)) * (1.0 + 1.5 * flare);
	vec3 hot = vec3(1.0, .97, 1.0);
	vec3 violet = vec3(.66, .42, 1.0);
	vec3 rose = vec3(1.0, .45, .85);
	vec3 disk_col = mix(hot, mix(violet, rose, smoothstep(.5, .9, d)), smoothstep(CORE + .05, .6, d));
	vec3 col = behind;
	col = mix(col, vec3(.55, .3, .95), stream * .55);
	col = mix(col, vec3(.04, .0, .1), smoothstep(.55, CORE, r) * .55);
	col = mix(col, disk_col, clamp(disk, 0.0, 1.0));
	col += vec3(.75, .6, 1.0) * halo * .8;
	col = mix(col, vec3(0.0), step(r, CORE) * (1.0 - clamp(disk, 0.0, 1.0)));
	col = mix(col, hot, clamp(ring, 0.0, 1.0));
	// The flare: white-violet light blooming out from the core, and a ring of it rolling outward.
	float bloom = flare * smoothstep(1.0, CORE, r) * step(CORE, r);
	float wave = flare * exp(-pow((r - (1.0 - flare) * .8 - .2) / .05, 2.0));
	col += vec3(.8, .68, 1.0) * (bloom * .38 + wave * .9);
	float edge = smoothstep(1.0, .8, r);
	COLOR = vec4(col, edge);
}

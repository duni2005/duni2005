shader_type canvas_item;
// Sunlight over the meadow: drifting tree-canopy shadows with soft edges and dappled leaf gaps,
// slow warm sun shafts from the top-left, and a few pollen motes. UV is arena position in units of
// 800 (the small garden); `arena` is the garden's side in the same units. All noise comes from a
// seamless texture and every time-driven value arrives already wrapped (FieldLight), so nothing
// breaks into blocks at the phone's lower float precision.
uniform sampler2D canopy : repeat_enable, filter_linear_mipmap;
uniform float arena = 1.0;
uniform vec2 drift;      // canopy drift per layer, in texture tiles (0..1)
uniform vec2 drift_mid;
uniform vec2 drift_fine;
uniform vec2 drift_fleck;
uniform vec2 drift2;     // the warp's drift
uniform vec2 sway;       // the wind's small back-and-forth
uniform float ray_shift; // sun shafts sliding sideways (0..1)
uniform float ray_shift2;
uniform float phase;     // 0..TAU: shafts breathing
uniform vec2 mote_frac;  // pollen drift within one cell
uniform vec2 mote_cell;  // pollen drift in whole cells (0..255)
uniform float twinkle;   // 0..TAU

void fragment() {
	highp vec2 p = UV;
	// Trees stand around the hedge: thicker cover near it and beyond, lighter over the middle.
	float inner = min(min(p.x, p.y), min(arena - p.x, arena - p.y));
	float near = 1.0 - smoothstep(-0.05, 0.38, inner);
	float outside = max(-inner, 0.0);
	// Canopy: big soft masses, leaf clusters and fine leaves, gently warped so the edges curl.
	vec2 w = texture(canopy, p * 0.3 + drift2).gb - 0.5;
	float big = texture(canopy, p * 0.5 + drift + w * 0.06).r;
	float mid = texture(canopy, p * 0.5 + drift_mid + sway + w * 0.04).g;
	float fine = texture(canopy, p * 0.5 + drift_fine + sway * 2.0).b;
	float leaves = big * 0.58 + mid * 0.30 + fine * 0.12;
	float cover = mix(0.60, 0.46, near);
	float shade = smoothstep(cover - 0.015, cover + 0.085, leaves);
	shade *= mix(0.55, 1.0, near);
	// Sun flecks: small soft spots of light where the leaves part.
	float fleck = texture(canopy, p * 0.8 + drift_fleck + sway * 3.0).b;
	float gaps = smoothstep(0.80, 0.93, fleck) * smoothstep(0.2, 0.7, shade);
	// Sun shafts: soft diagonal bands from the top-left that slide and breathe slowly.
	float along = dot(p, vec2(0.876, 0.482));
	float across = dot(p, vec2(-0.482, 0.876));
	float band = texture(canopy, vec2(across * 0.25 + ray_shift, 0.31)).r;
	float band2 = texture(canopy, vec2(across * 0.25 + ray_shift2, 0.73)).g;
	float rays = smoothstep(0.55, 0.95, band * 0.7 + band2 * 0.3);
	rays *= (0.6 + 0.4 * sin(phase + across * 2.0)) * (1.0 - smoothstep(0.0, 1.5 * arena, along));
	float glow = 0.08 * (1.0 - smoothstep(0.0, 1.2 * arena, along));
	// Pollen: sparse motes drifting down through the light.
	highp vec2 g = p * 22.0 + mote_frac;
	vec2 cell = floor(g);
	vec4 rnd = texelFetch(canopy, ivec2(mod(cell + mote_cell, 256.0)), 0);
	vec2 at = vec2(fract(rnd.a * 7.31), fract(rnd.a * 13.7)) * 0.6 + 0.2;
	float mote = step(0.93, rnd.a) * smoothstep(0.11, 0.02, length(fract(g) - at)) * (0.55 + 0.45 * sin(twinkle + rnd.a * 40.0));
	// The light thins out where the scenery turns to night beyond the trees; the shade carries on.
	float lit = 1.0 - smoothstep(0.1, 0.45, outside);
	float dark = 0.30 * shade * (1.0 - gaps);
	float light = ((rays * 0.18 + glow) * (1.0 - shade * 0.75) + gaps * 0.20 + mote * 0.5) * lit;
	vec3 sun = vec3(1.0, 0.93, 0.68);
	vec3 umbra = vec3(0.03, 0.11, 0.13);
	float a = dark + light;
	COLOR = vec4((umbra * dark + sun * light) / max(a, 0.001), clamp(a, 0.0, 0.8));
}

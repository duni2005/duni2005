shader_type canvas_item;
// Sunlight over the meadow: drifting tree-canopy shadows with dappled leaf gaps, slow warm sun
// shafts from the top-left, and a few pollen motes. UV is arena position in units of 800 (the
// small garden); `arena` is the garden's side in the same units.
uniform float arena = 1.0;
uniform float strength = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int k = 0; k < 3; k++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

void fragment() {
	vec2 p = UV;
	float t = TIME;
	vec2 wind = vec2(0.018, 0.010) * t;
	// Distance outside the garden (0 inside); the trees stand around the hedge.
	vec2 c = clamp(p, vec2(0.0), vec2(arena));
	float outside = length(p - c);
	float inner = min(min(p.x, p.y), min(arena - p.x, arena - p.y));
	float edge = 1.0 - smoothstep(0.0, 0.32, max(inner, 0.0));
	// Canopy shadow: soft blobs that sway with the wind, thick near the hedge and beyond it,
	// thin passing patches over the middle.
	vec2 sway = vec2(sin(t * 0.35), cos(t * 0.27)) * 0.012;
	float canopy = fbm(p * 3.2 + wind + sway);
	float cover = mix(0.62, 0.40, max(edge, step(0.001, outside)));
	float shade = smoothstep(cover, cover + 0.16, canopy);
	// Leaf gaps: small bright spots of sun inside the shade.
	float gaps = smoothstep(0.70, 0.82, noise(p * 15.0 + wind * 3.0 + sway * 4.0)) * shade;
	// Sun shafts: broad diagonal bands that breathe slowly, brightest near the top-left.
	float along = dot(p, normalize(vec2(1.0, 0.55)));
	float across = dot(p, normalize(vec2(-0.55, 1.0)));
	float rays = pow(0.5 + 0.5 * sin(across * 7.0 + noise(vec2(across * 3.0, t * 0.12)) * 3.0 + t * 0.15), 4.0);
	rays *= (0.55 + 0.45 * sin(t * 0.4 + across * 2.0)) * smoothstep(1.7 * arena, 0.0, along);
	// Pollen: sparse motes drifting down the light.
	vec2 g = p * 26.0 + vec2(t * 0.25, -t * 0.4);
	vec2 cell = floor(g);
	float r = hash(cell);
	vec2 at = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 + 0.2;
	float mote = step(0.9, r) * smoothstep(0.12, 0.0, length(fract(g) - at)) * (0.5 + 0.5 * sin(t * 2.0 + r * 40.0));
	// Fade everything out where the scenery turns to night beyond the trees.
	float fade = (1.0 - smoothstep(0.15, 0.5, outside)) * strength;
	vec4 dark = vec4(0.02, 0.10, 0.12, 0.34 * shade * (1.0 - gaps));
	vec3 sun = vec3(1.0, 0.93, 0.66);
	float glow = 0.09 * smoothstep(1.2 * arena, 0.0, along);
	float light = (rays * 0.22 + glow) * (1.0 - shade * 0.7) + gaps * 0.22 + mote * 0.55;
	float a = dark.a + light;
	vec3 col = (dark.rgb * dark.a + sun * light) / max(a, 0.001);
	COLOR = vec4(col, clamp(a, 0.0, 0.8) * fade);
}

shader_type canvas_item;
// Grade card face (ArenaCard): the face colour with the grade's companion tone rising from the
// bottom in soft waves, strongest at the top; the darker lip under it. Drawn behind the card.
uniform vec2 box_size = vec2(100.0, 100.0);
uniform vec2 face_size = vec2(98.0, 98.0);
uniform vec4 face : source_color = vec4(0.1, 0.12, 0.18, 1.0);
uniform vec4 tone : source_color = vec4(0.2, 0.25, 0.4, 1.0);
uniform vec4 lip_color : source_color = vec4(0.04, 0.05, 0.08, 1.0);
uniform float radius = 12.0;
uniform float lip = 3.0;
uniform float seed = 0.0;
uniform float speed = 1.0;
// Light motes falling from the top for the higher grades: 0 none, up to 1 (전설: most and brightest).
uniform float sparkle = 0.0;
uniform vec4 spark_color : source_color = vec4(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
// One layer of motes: each cell of `cell` px may hold one, drifting down at `fall` px/s and twinkling.
float motes(vec2 px, float t, float cell, float fall, float chance) {
	vec2 g = vec2(px.x, px.y - t * fall) / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = hash(id + seed);
	if (h > chance) return 0.0;
	vec2 at = vec2(hash(id + 3.1), hash(id + 7.7)) * 0.6 + 0.2;
	float d = length((f - at) * cell);
	float r = mix(0.7, 1.5, hash(id + 1.3));
	float twinkle = 0.6 + 0.4 * sin(t * 3.0 + h * 40.0);
	return (smoothstep(r + 2.5, 0.0, d) * 0.4 + smoothstep(r, 0.0, d)) * twinkle;
}

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	// The card's own fade (modulate) arrives in COLOR: keep it, so the face fades with the card.
	vec4 tint = COLOR;
	vec2 px = UV * box_size;
	vec2 half_size = face_size * 0.5;
	vec2 centre = vec2(1.0) + half_size;
	float in_face = clamp(0.5 - rounded_box(px - centre, half_size, radius), 0.0, 1.0);
	float in_lip = clamp(0.5 - rounded_box(px - centre - vec2(0.0, lip), half_size, radius), 0.0, 1.0);
	vec2 uv = (px - vec2(1.0)) / face_size; // 0..1 over the face, y down
	float t = TIME * speed + seed;
	// Two slow swells along the width bend the rising front; thin bands drift upward through it.
	float swell = sin(uv.x * 7.5 + t * 1.3) * 0.045 + sin(uv.x * 13.0 - t * 0.9) * 0.025;
	float rise = 1.0 - smoothstep(0.0, 0.9, uv.y + swell * 2.0);
	float bands = 0.5 + 0.5 * sin((uv.y + swell * 1.6) * 16.0 + t * 2.6);
	float amount = rise * (0.6 + 0.4 * bands) * tone.a;
	// A faint light along each crest, so the waves read as rising ripples.
	float crest = pow(bands, 10.0) * rise * 0.22;
	vec4 lit = vec4(mix(face.rgb, tone.rgb, amount) + tone.rgb * crest, face.a);
	if (sparkle > 0.0) {
		// Sparse: a few more and brighter per grade, never a crowd.
		float m = motes(px, t, mix(40.0, 26.0, sparkle), 7.0, mix(0.22, 0.42, sparkle));
		if (sparkle > 0.9) m += motes(px + vec2(13.0, 5.0), t * 1.2, 30.0, 10.0, 0.18) * 0.8;
		// Born near the top, fading out slowly on the way down.
		m *= smoothstep(0.0, 0.08, uv.y) * (1.0 - smoothstep(0.05, 0.8, uv.y)) * mix(0.6, 1.0, sparkle);
		lit.rgb += spark_color.rgb * m;
	}
	vec4 under = vec4(lip_color.rgb, lip_color.a * in_lip);
	COLOR = mix(under, lit, in_face);
	COLOR.a = max(in_face * face.a, under.a);
	COLOR *= tint;
}

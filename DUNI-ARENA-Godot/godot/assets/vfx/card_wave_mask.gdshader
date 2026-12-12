shader_type canvas_item;
// The shared rising-wave pattern for strategy cards (CardWave): alpha = how much of the card's
// tone shows, brightness lifts along the crests. Twice as wide as a card, so each card can
// sample its own window of it.
void fragment() {
	vec2 uv = vec2(UV.x * 2.0, UV.y);
	float t = TIME;
	float swell = sin(uv.x * 7.5 + t * 1.3) * 0.045 + sin(uv.x * 13.0 - t * 0.9) * 0.025;
	float rise = 1.0 - smoothstep(0.0, 0.9, uv.y + swell * 2.0);
	float bands = 0.5 + 0.5 * sin((uv.y + swell * 1.6) * 16.0 + t * 2.6);
	float crest = pow(bands, 10.0) * rise * 0.3;
	COLOR = vec4(vec3(0.75 + crest), clamp(rise * (0.6 + 0.4 * bands), 0.0, 1.0));
}

shader_type canvas_item;
// Main menu painting: a breeze over the meadow. Below the horizon the grass and flowers sway in
// fine ripples, stronger where a gust passes, and each gust leaves a soft sheen moving across the
// grass; the sky keeps still but a faint glint drifts along it.
uniform float horizon = 0.54;
uniform float sway = 0.0022;
uniform float on = 1.0;
// The vertex colour (the draw's modulate); COLOR in fragment() already holds texture * modulate.
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 uv = UV;
	float grass = smoothstep(horizon, horizon + 0.12, uv.y);
	// Gusts roll in from the left, slanting with the hills.
	float gust = 0.5 + 0.5 * sin(uv.x * 7.0 - TIME * 1.1 + uv.y * 11.0);
	gust *= 0.55 + 0.45 * sin(uv.x * 2.3 - TIME * 0.45 + 1.3);
	float ripple = sin(uv.y * 260.0 + TIME * 2.6 + uv.x * 35.0) * 0.6 + sin(uv.y * 120.0 - TIME * 1.7 + uv.x * 18.0) * 0.4;
	// Nearer grass (lower on screen) moves more.
	float near = mix(0.35, 1.0, clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0));
	uv.x += ripple * sway * grass * near * (0.35 + gust) * on;
	vec4 c = texture(TEXTURE, uv);
	c.rgb += vec3(0.07, 0.09, 0.03) * grass * pow(gust, 4.0) * on;
	// A faint glint drifting across the sky.
	float sky = 1.0 - smoothstep(horizon - 0.08, horizon, uv.y);
	float glint = pow(0.5 + 0.5 * sin((uv.x * 0.8 + uv.y) * 6.0 - TIME * 0.35), 10.0);
	c.rgb += vec3(0.05, 0.06, 0.08) * sky * glint * on;
	COLOR = c * tint;
}

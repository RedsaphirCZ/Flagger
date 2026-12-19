shader_type canvas_item;
// A huge pixelated flag rippling behind the table, with a faint
// latitude/longitude grid. Colours are tweened per screen.

uniform vec4 col_a : source_color = vec4(0.06, 0.07, 0.16, 1.0);
uniform vec4 col_b : source_color = vec4(0.10, 0.13, 0.29, 1.0);
uniform vec4 col_accent : source_color = vec4(0.55, 0.12, 0.20, 1.0);
uniform float pixel = 4.0;
uniform float speed = 1.0;

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 fc = floor(FRAGCOORD.xy / pixel) * pixel;
	vec2 uv = fc / res.y;
	float t = TIME * 0.35 * speed;

	float phase = uv.x * 4.0 - t * 2.2 + uv.y * 1.5;
	float wave = sin(phase) * 0.06 + sin(uv.x * 9.0 - t * 3.1) * 0.02;
	float y = uv.y + wave;

	float diag = y * 1.2 + uv.x * 0.35;
	float band = step(0.5, fract(diag * 1.5 - t * 0.08));
	vec3 c = mix(col_a.rgb, col_b.rgb, band);

	float acc = 1.0 - smoothstep(0.05, 0.07, abs(fract(diag * 0.5 - t * 0.027) - 0.5));
	c = mix(c, col_accent.rgb, acc * 0.6);

	float slope = cos(phase);
	c *= 0.76 + 0.32 * (slope * 0.5 + 0.5);

	vec2 g = abs(fract(uv * 5.0 + vec2(t * 0.05, wave * 2.0)) - 0.5);
	float grid = smoothstep(0.47, 0.5, max(g.x, g.y));
	c += grid * 0.035;

	vec2 sc = FRAGCOORD.xy / res;
	float v = smoothstep(0.95, 0.3, distance(sc, vec2(0.5)));
	c *= mix(0.5, 1.0, v);

	COLOR = vec4(c, 1.0);
}

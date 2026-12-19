shader_type canvas_item;
// Light CRT post-process: barrel curve, RGB split, scanlines, vignette.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float curvature = 0.06;
uniform float scanline = 0.13;
uniform float aberration = 1.2;
uniform float vignette = 0.5;

void fragment() {
	vec2 cc = SCREEN_UV - 0.5;
	float d = dot(cc, cc);
	vec2 uv = 0.5 + cc * (1.0 + curvature * d);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 px = vec2(SCREEN_PIXEL_SIZE.x * aberration, 0.0);
		vec3 c;
		c.r = textureLod(screen_tex, uv + px, 0.0).r;
		c.g = textureLod(screen_tex, uv, 0.0).g;
		c.b = textureLod(screen_tex, uv - px, 0.0).b;
		float s = 0.5 + 0.5 * sin(uv.y / SCREEN_PIXEL_SIZE.y * 3.14159);
		c *= 1.0 - scanline * s;
		c *= 1.0 - vignette * d;
		c *= 1.04;
		COLOR = vec4(c, 1.0);
	}
}

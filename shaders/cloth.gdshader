shader_type canvas_item;
// Cloth shading for flags: a travelling highlight/shadow ripple.
// The phase uses world position so neighbouring flags wave out of sync.

varying vec2 local_pos;
varying vec2 world_pos;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float w = sin(local_pos.x * 0.085 + world_pos.x * 0.004 - TIME * 2.6 + local_pos.y * 0.03);
	COLOR.rgb *= 0.9 + 0.12 * w;
	COLOR.rgb += vec3(0.06) * smoothstep(0.65, 1.0, w);
}

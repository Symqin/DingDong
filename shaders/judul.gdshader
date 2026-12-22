shader_type canvas_item;
// Judul berdarah: sesekali bergetar dan meredup seperti lampu rusak.
uniform float shake = 5.0;
float h(float n) { return fract(sin(n * 91.7) * 4375.5); }
void vertex() {
	float t = floor(TIME * 14.0);
	float on = step(0.93, h(floor(TIME * 1.7))) ;
	VERTEX += (vec2(h(t + float(VERTEX_ID / 4)), h(t * 1.3 + float(VERTEX_ID / 4) * 2.1)) - 0.5) * shake * on;
	float dim = mix(1.0, 0.35 + 0.65 * h(t * 0.7), on);
	COLOR.rgb *= (0.92 + 0.08 * sin(TIME * 1.3)) * dim;
}

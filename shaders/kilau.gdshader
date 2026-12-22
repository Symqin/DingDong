shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Kilau bintang bersudut empat yang selalu menghadap kamera.
uniform vec3 color : source_color = vec3(1.0, 0.82, 0.45);
uniform float brightness = 2.2;
instance uniform float strength = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// Ditarik sedikit ke arah kamera supaya tidak terpotong benda di bawahnya.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz -= normalize(v.xyz) * 0.06;
	POSITION = PROJECTION_MATRIX * v;
}
float star(vec2 p, float size, float angle) {
	p = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * p / max(size, 0.001);
	float d = length(p);
	float ray = exp(-abs(p.x) * 38.0) * exp(-abs(p.y) * 5.0) + exp(-abs(p.y) * 38.0) * exp(-abs(p.x) * 5.0);
	return (ray + exp(-d * d * 60.0) * 1.2) * smoothstep(1.0, 0.4, d);
}
float blink(float speed, float phase) { return pow(max(0.0, sin(TIME * speed + phase)), 6.0); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float s = star(p, 0.45 + 0.5 * blink(2.6, 0.0), 0.12 * sin(TIME * 0.9)) * (0.35 + blink(2.6, 0.0));
	s += star(p - vec2(0.42, 0.34), 0.42, 0.4) * blink(3.7, 1.7);
	s += star(p - vec2(-0.45, 0.12), 0.36, -0.3) * blink(3.1, 3.6);
	s += star(p - vec2(0.12, -0.5), 0.32, 0.2) * blink(4.3, 5.0);
	s *= smoothstep(1.0, 0.8, max(abs(p.x), abs(p.y)));
	ALBEDO = color * s * brightness * strength;
}

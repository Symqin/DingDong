shader_type spatial;
// Tembok plester dua warna dengan noda lembap dan cat mengelupas.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 upper : source_color = vec3(0.62, 0.56, 0.44);
uniform vec3 lower : source_color = vec3(0.16, 0.29, 0.27);
uniform float split = 1.15;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
vec2 plane(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.x > 0.6 ? p.zy : (a.z > 0.6 ? p.xy : p.xz);
}
float h(vec2 uv) {
	float peel = smoothstep(0.60, 0.64, texture(noise, uv * 0.21 + 0.3).r);
	return texture(noise, uv * 1.7).r * 0.35 - peel * 0.5;
}
void fragment() {
	vec2 uv = plane(wp, wn);
	float big = texture(noise, uv * 0.13).r;
	float fine = texture(noise, uv * 1.9).r;
	float drip = texture(noise, vec2(uv.x * 0.9, uv.y * 0.07)).r;
	float peel = smoothstep(0.60, 0.64, texture(noise, uv * 0.21 + 0.3).r);
	vec3 c = mix(lower, upper, step(split, wp.y));
	c = mix(c, vec3(0.13, 0.06, 0.035), smoothstep(0.035, 0.025, abs(wp.y - split)));
	c *= 0.72 + 0.45 * fine;
	c *= mix(1.0, 0.45, smoothstep(0.52, 0.75, drip) * smoothstep(0.8, 3.0, wp.y));
	c *= mix(0.45, 1.0, smoothstep(0.0, 0.5, wp.y + big * 0.3));
	c = mix(c, vec3(0.33, 0.31, 0.28) * (0.6 + 0.5 * fine), peel * 0.85);
	float e = 0.006;
	float h0 = h(uv);
	vec2 g = vec2(h(uv + vec2(e, 0.0)) - h0, h(uv + vec2(0.0, e)) - h0) / e * 0.012;
	vec3 a = abs(wn);
	vec3 tu = a.x > 0.6 ? vec3(0, 0, 1) : vec3(1, 0, 0);
	vec3 tv = (a.x > 0.6 || a.z > 0.6) ? vec3(0, 1, 0) : vec3(0, 0, 1);
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(tu * g.x + tv * g.y, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.6, step(wp.y, split) * (1.0 - peel));
	SPECULAR = 0.35;
}

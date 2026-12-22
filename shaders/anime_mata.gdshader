shader_type spatial;
// Bola mata dan iris. rage 1 = putih mata menghitam, iris mengecil dan menyala.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool is_iris = false;
uniform vec2 iris_center = vec2(0.25, 0.51);
instance uniform float rage = 0.0;
void fragment() {
	vec2 uv = UV;
	if (is_iris) {
		vec2 c = vec2(uv.x < 0.5 ? iris_center.x : 1.0 - iris_center.x, iris_center.y);
		uv = c + (uv - c) * mix(1.0, 2.1, rage);
	}
	vec4 t = texture(tex, uv);
	ALBEDO = is_iris ? t.rgb * 0.75 : mix(t.rgb * 0.62, vec3(0.02, 0.0, 0.01), rage);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = is_iris ? (t.rgb * mix(0.25, 1.5, rage) + vec3(0.9, 0.05, 0.03) * rage * 0.8) : vec3(0.0);
}
void light() { DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.85; }

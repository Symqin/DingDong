shader_type spatial;
render_mode cull_disabled;
// Bahan anime bertekstur untuk Tamu: dua nada warna, batas tegas.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.50, 0.44, 0.62);
uniform float edge = 0.0;
// Lebar peralihan terang ke gelap; kecil = tegas seperti kartun, besar = menyatu dengan ruangan.
uniform float softness = 0.28;
uniform float cutoff = 0.5;
// Makin ke bawah dari ketinggian ini makin mengayun (rambut, kelim gaun).
uniform float sway_top = 0.0;
uniform float sway = 0.0;
void vertex() {
	float k = clamp((sway_top - VERTEX.y) * 2.0, 0.0, 1.0);
	k *= k * sway;
	VERTEX.x += sin(TIME * 1.5 + VERTEX.y * 5.0 + VERTEX.z * 4.0) * 0.022 * k;
	VERTEX.z += cos(TIME * 1.2 + VERTEX.y * 4.0 + VERTEX.x * 5.0) * 0.018 * k;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) { ALBEDO *= 0.4; }
}
void light() {
	float l = smoothstep(edge, edge + softness, dot(NORMAL, LIGHT)) * smoothstep(0.0, 0.25, ATTENUATION);
	DIFFUSE_LIGHT += mix(shade * 0.6, vec3(1.0), l) * ATTENUATION * LIGHT_COLOR / PI;
}

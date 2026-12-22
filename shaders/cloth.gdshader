shader_type spatial;
render_mode cull_disabled;
// Kain: UV.y 0 = atas, 1 = ujung bawah.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.7, 0.66, 0.56);
uniform float dirt = 0.7;
uniform float sway = 0.0;
uniform float glowback = 0.15;
void vertex() {
	float k = UV.y * UV.y * sway;
	VERTEX.x += sin(TIME * 1.7 + VERTEX.y * 5.0) * 0.02 * k;
	VERTEX.z += cos(TIME * 1.3 + VERTEX.x * 6.0) * 0.02 * k;
}
void fragment() {
	float n = texture(noise, UV * vec2(2.0, 1.0)).r;
	float n2 = texture(noise, UV * vec2(5.0, 3.0) + 0.4).r;
	float weave = 0.9 + 0.1 * sin(UV.x * 900.0) * sin(UV.y * 700.0);
	vec3 c = tint * (0.75 + 0.4 * n2) * weave;
	float d = smoothstep(0.35, 1.15, UV.y + (n - 0.5) * 1.1) * dirt;
	c = mix(c, vec3(0.030, 0.019, 0.012), d);
	c = mix(c, vec3(0.045, 0.006, 0.004), smoothstep(0.62, 0.72, n) * dirt * 0.75);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	BACKLIGHT = tint * glowback;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

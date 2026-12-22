shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.23, 0.11, 0.055);
uniform float gloss = 0.5;
uniform float grain = 1.0;
varying vec3 op;
void vertex() { op = MODEL_MATRIX[3].xyz; }
void fragment() {
	vec2 uv = UV + op.xz * 0.37;
	float warp = texture(noise, uv * vec2(0.25, 0.6)).r;
	float g = texture(noise, vec2(uv.x * 0.22, uv.y * 4.0 + warp * 0.5)).r;
	float fine = texture(noise, vec2(uv.x * 0.8, uv.y * 13.0)).r;
	float wear = texture(noise, uv * 0.7 + 0.2).r;
	vec3 c = tint * mix(1.0, mix(0.45, 1.45, smoothstep(0.25, 0.75, g)), grain) * (0.75 + 0.5 * fine);
	c = mix(c, tint * 1.9 + 0.02, smoothstep(0.66, 0.8, wear) * 0.35);
	ALBEDO = c;
	ROUGHNESS = clamp(1.0 - gloss + (fine - 0.5) * 0.35, 0.15, 1.0);
	SPECULAR = 0.45;
}

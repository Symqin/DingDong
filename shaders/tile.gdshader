shader_type spatial;
// Tegel kunci: ubin semen bermotif rumah tua Indonesia.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz / 0.32;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 q = abs(f);
	float aa = fwidth(p.x) * 1.2 + 0.004;
	vec3 cream = vec3(0.50, 0.43, 0.31);
	vec3 red = vec3(0.24, 0.065, 0.045);
	vec3 teal = vec3(0.07, 0.15, 0.15);
	vec3 ochre = vec3(0.42, 0.25, 0.08);
	vec3 c = cream;
	float corner = length(q - 0.5);
	c = mix(c, red, smoothstep(aa, -aa, abs(corner - 0.33) - 0.045));
	c = mix(c, teal, smoothstep(aa, -aa, corner - 0.2));
	float petal = min(length(q * vec2(1.0, 2.6)), length(q * vec2(2.6, 1.0)));
	c = mix(c, ochre, smoothstep(aa, -aa, petal - 0.36));
	c = mix(c, teal, smoothstep(aa, -aa, petal - 0.22));
	c = mix(c, cream, smoothstep(aa, -aa, q.x + q.y - 0.09));
	c = mix(c, vec3(0.28, 0.24, 0.18), smoothstep(0.02, 0.2, aa) * 0.6);
	float r = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5);
	float n = texture(noise, wp.xz * 0.35).r;
	float big = texture(noise, wp.xz * 0.09 + 0.5).r;
	c *= 0.7 + 0.25 * r;
	c *= mix(0.55, 1.1, smoothstep(0.25, 0.65, n));
	float grout = smoothstep(0.485 - aa, 0.49 + aa, max(q.x, q.y));
	c = mix(c, vec3(0.05), grout * 0.8);
	ALBEDO = c;
	ROUGHNESS = clamp(mix(0.22, 0.75, smoothstep(0.35, 0.7, big * 0.5 + n * 0.5)) + grout * 0.4, 0.0, 1.0);
	SPECULAR = 0.5;
	vec2 tilt = (vec2(r, fract(r * 7.3)) - 0.5) * 0.035;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz);
}

shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float danger = 0.0;
// Tanda Tamu dekat: arah di layar (atas = depan, bawah = belakang), denyut jantung, dan warnanya.
uniform vec2 threat = vec2(0.0);
uniform float beat = 0.0;
uniform vec3 threat_color : source_color = vec3(0.50, 0.015, 0.025);
uniform float threat_strength = 1.0;
uniform float peep = 0.0;
uniform float grain = 0.045;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 da = d * vec2(asp, 1.0);
	float r2 = dot(da, da);
	uv = 0.5 + d * mix(1.0, 0.62 + 1.5 * r2, peep);
	float ca = (0.0012 + 0.005 * danger) * (r2 * 2.0 + 0.1);
	vec3 c;
	c.r = texture(screen, uv + d * ca * 4.0).r;
	c.g = texture(screen, uv).g;
	c.b = texture(screen, uv - d * ca * 4.0).b;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(1.05, 0.95, 0.93), 0.12 + danger * 0.35);
	c *= 1.0 - smoothstep(0.18, 1.0 - danger * 0.35, r2) * (0.75 + danger * 0.25);
	c += (hash(uv * 913.0 + fract(TIME * 7.13)) - 0.5) * grain * (1.0 + danger);
	vec2 e = abs(d) * 2.0;
	float edge = smoothstep(0.74, 1.16, pow(pow(e.x, 4.0) + pow(e.y, 4.0), 0.25) + 0.025 * sin(atan(d.y, d.x) * 9.0 + TIME) * danger);
	float side = 0.10 + 0.90 * smoothstep(0.25, 0.95, dot(normalize(d + 0.0001), threat));
	float glow = edge * side * smoothstep(0.08, 0.75, danger) * (0.45 + 0.75 * beat) * threat_strength;
	c = mix(c, threat_color, clamp(glow, 0.0, 0.85) * step(0.01, dot(threat, threat)));
	c = mix(c, c * smoothstep(0.46, 0.38, length(da)), peep);
	COLOR = vec4(c, 1.0);
}

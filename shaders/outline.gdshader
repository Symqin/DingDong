shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Garis tepi anime: salinan bentuk yang sedikit digembungkan.
uniform vec3 line_color : source_color = vec3(0.035, 0.02, 0.035);
uniform float width = 0.0032;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = line_color; }

shader_type spatial;
render_mode unshaded, shadows_disabled;
// Pemandangan taman buram di balik jendela.
uniform float glow = 1.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
void fragment(){
 vec2 u = UV * vec2(6.0, 5.0);
 vec3 c = mix(vec3(0.16,0.27,0.10), vec3(0.80,0.90,0.86), smoothstep(0.3, 1.0, 1.0 - UV.y + 0.15 * sin(UV.x * 9.0)));
 for (int k = 0; k < 3; k++) {
  float s = 1.0 + float(k) * 0.9; vec2 q = u * s + float(k) * 7.3; vec2 i = floor(q), f = fract(q);
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
   vec2 g = vec2(float(x), float(y)); float r = h(i + g + float(k));
   vec2 o = g + vec2(r, h(i + g + 9.0)) - f; float d = length(o * vec2(1.0, 0.8 + r * 0.7));
   vec3 l = mix(vec3(0.13,0.26,0.06), vec3(0.58,0.74,0.24), r); if (r > 0.86) l = vec3(1.0,0.97,0.78);
   c = mix(c, l, smoothstep(0.62, 0.30, d) * 0.42);
  }
 }
 c = mix(vec3(dot(c, vec3(0.33))), c, 0.62); ALBEDO = pow(c, vec3(1.5)) * 1.5 * glow;
}

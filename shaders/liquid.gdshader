shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Permukaan cairan: riak saat diaduk, gelembung saat mendidih, bercak minyak.
uniform vec4 tint : source_color = vec4(0.7,0.8,0.85,0.4);
uniform float boil = 0.0;
uniform float stirv = 0.0;
uniform float oilv = 0.0;
varying vec3 op;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float bub(vec2 p, float t){ float m = 0.0; vec2 i = floor(p), f = fract(p);
 for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++){ vec2 g = vec2(float(x),float(y)); float r = h(i+g); float ph = fract(t * (0.6 + r) + r * 7.0);
  float d = length(g + vec2(r, h(i+g+3.0)) - f); float R = 0.42 * ph; m = max(m, smoothstep(R, R - 0.1, d) * smoothstep(1.0, 0.8, ph) * (0.4 + 0.6 * smoothstep(R * 0.4, R, d))); } return m; }
void vertex(){ op = VERTEX; }
void fragment(){
 float t = TIME; vec2 p = op.xz * 60.0;
 float b = bub(p, t * 1.6) * boil;
 float rp = sin(p.x * 1.7 + t * 3.0) * cos(p.y * 1.9 - t * 2.3) * (0.03 + 0.16 * stirv + 0.12 * boil);
 vec3 c = tint.rgb;
 float o = smoothstep(0.80, 0.86, h(floor(p * 0.0)) + 0.5 * sin(p.x * 0.9 + sin(p.y * 0.7)) * cos(p.y * 1.1)) * oilv;
 c = mix(c, c * vec3(1.25,1.1,0.6) + vec3(0.08,0.04,0.0), o * 0.6);
 ALBEDO = mix(c, vec3(0.95), b * 0.45);
 ALPHA = clamp(tint.a + b * 0.4, 0.0, 1.0);
 ROUGHNESS = 0.05 + 0.1 * b; SPECULAR = 0.6;
 NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rp + b * 0.4, 0.0, rp - b * 0.3, 0.0)).xyz);
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Bahan makanan: variasi warna organik, kelembapan permukaan, bintik kecokelatan.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(0.0);
uniform float freq = 40.0;
uniform float wet = 0.35;
uniform float vari = 0.22;
varying vec3 op;
varying vec4 ic;
float h(vec3 p){ p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x){ vec3 i = floor(x), f = fract(x); f = f*f*(3.0-2.0*f);
 return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ op = VERTEX + vec3(float(INSTANCE_ID % 97) * 0.037); ic = COLOR; }
void fragment(){
 float a = n3(op * freq), b = n3(op * freq * 3.7 + 5.0);
 float k = a * 0.65 + b * 0.35;
 vec3 c = tint.rgb * pow(ic.rgb, vec3(2.2));
 if (tint2.a > 0.0) c = mix(c, tint2.rgb, smoothstep(0.5, 0.62, a) * tint2.a);
 c *= 1.0 + (k - 0.5) * 2.0 * vari;
 // ic.a menyimpan kecokelatan: 1 = mentah, 0 = gosong
 float br = 1.0 - ic.a;
 c = mix(c, vec3(0.20,0.075,0.02), smoothstep(0.35, 0.75, br * 0.9 + (k - 0.5) * 0.7) * min(br * 1.6, 1.0));
 ALBEDO = c;
 ROUGHNESS = clamp(0.75 - wet * 0.55 + (b - 0.5) * 0.25, 0.12, 1.0);
 SPECULAR = 0.35 + wet * 0.3;
 BACKLIGHT = c * 0.25;
}

shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float power = 0.5;
void vertex(){ float w = sin(TIME * 23.0 + float(VERTEX_ID % 13) + float(INSTANCE_ID) * 2.1) * 0.12; VERTEX.y *= power * (1.0 + w * UV.y); VERTEX.xz *= 1.0 + w * 0.2; }
void fragment(){ float t = 1.0 - UV.y; vec3 c = mix(vec3(0.05,0.22,1.0), vec3(0.25,0.6,1.0), t); c += vec3(1.0,0.45,0.1) * smoothstep(0.75, 1.0, t) * 0.4 * power; ALBEDO = c * 1.6; ALPHA = smoothstep(0.0, 0.25, 1.0 - t) * 0.75 * step(0.02, power); }

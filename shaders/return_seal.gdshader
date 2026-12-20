shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

float stroke(float d, float w) {
 float aa = max(fwidth(d), 0.005);
 return 1.0-smoothstep(w, w+aa, abs(d));
}

void fragment() {
 vec2 p = fract(UV*4.0)*2.0-1.0;
 float r = length(p);
 float a = atan(p.y,p.x+0.00001);
 float sector = mod(a+PI/6.0, PI/3.0)-PI/6.0;
 vec2 q = vec2(cos(sector), sin(sector))*r;
 float hex = q.x-0.48;
 float diamond = abs(q.x-0.69)+0.65*abs(q.y);
 float ring = max(stroke(r-0.88,0.012),stroke(r-0.78,0.006));
 float mark = max(stroke(hex,0.014),stroke(diamond-0.105,0.01));
 float glint = stroke(r-0.83,0.024)*pow(abs(cos(18.0*a+TIME*0.48)),8.0);
 float line = max(max(ring,mark),glint);
 float aura = exp(-abs(hex)*16.0)+exp(-abs(r-0.83)*18.0);
 float pulse = 0.92+0.08*sin(TIME*2.0);
 ALBEDO = mix(vec3(1.0,0.19,0.46),vec3(1.0,0.9,0.82),line);
 ALPHA = COLOR.a*pulse*clamp(line+0.57*aura+0.17*(1.0-smoothstep(0.48,0.9,r)),0.0,1.0);
}

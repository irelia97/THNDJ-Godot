shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
uniform vec4 tint:source_color;
uniform float opacity=1.;
void fragment(){
 vec2 p=(UV-.5)*vec2(2.8,3.6);
 p.y+=.091*sin(TIME*1.85);
 float light=exp(-dot(p*p,vec2(3.9,1.45)))*(.15+.04*sin(TIME*2.3));
 for(int i=0;i<14;i++){
  float seed=float(i)*2.39996;
  float age=fract(TIME*.29+seed);
  float angle=TIME*1.68+seed;
  vec2 d=p-vec2((.71+.12*sin(seed))*cos(angle),1.1-2.2*age+.19*sin(angle));
  float flicker=sin(age*3.14159)*(.62+.38*sin(angle*3.));
  light+=flicker*(.22*exp(-110.*dot(d,d))+1.4*exp(-32.*(abs(d.x)+abs(d.y))));
 }
 ALBEDO=mix(tint.rgb,vec3(1.),.32);
 ALPHA=opacity*min(light,1.);
}

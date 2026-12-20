shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D sheet: source_color, filter_linear_mipmap, repeat_disable;
uniform bool plants;
uniform bool cliffs;
void fragment(){
 vec2 uv=UV;
 float id=round(COLOR.r*16.);
 if(cliffs){
  if(COLOR.g<.5)uv.x=1.-uv.x;
  uv=(vec2(mod(id,2.),floor(id*.5))+clamp(uv,.009,.991))*.5;
 }else if(plants){
  if(id==0. || id==3.)uv.x+=.009*(1.-uv.y)*sin(TIME*1.87+uv.y*3.+COLOR.g*10.);
  uv=(vec2(mod(id,2.),floor(id*.5))+clamp(uv,.009,.991))*.5;
 }
 else if(id==1.)uv.x=1.-uv.x;
 vec4 c=texture(sheet,uv);
 ALBEDO=c.rgb*mix(vec3(.82,.88,1.04),vec3(1.08,1.,.85),COLOR.g);
 ALPHA=smoothstep(.035,.9,c.a);
}

shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D ground : source_color, filter_linear;
uniform sampler2D sky : source_color, filter_linear, repeat_enable;
uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D wall : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 dims;

vec2 atlas(vec2 cell,vec2 uv){
 return cell*.5+.002+.496*clamp(uv,vec2(0.),vec2(1.));
}
vec2 fold(vec2 pos){
 return 1.-abs(mod(pos,2.)-1.);
}
void fragment(){
 vec2 p=UV*dims;
 vec2 f=fract(p);
 vec3 tile=round(texture(tiles,UV).rgb*255.);
 int kind=int(tile.r);
 vec4 original=texture(ground,UV);
 vec3 clouds=texture(sky,SCREEN_UV*vec2(1.,-.85)+vec2(.003*TIME,.93)).rgb;
 vec3 surface=mix(clouds,original.rgb,original.a);
 vec3 sand=texture(stone,atlas(vec2(1,0),fold(p/12.))).rgb;
 float shade=.92+.045*cos(p.x*1.08+p.y*.5)+.03*sin(p.y*.91);
 if(kind==1 || kind==9){
  vec3 path=texture(stone,atlas(vec2(0),fold(p/vec2(5.,5.35)))).rgb;
  surface=path*vec3(.78,.68,.61)*shade;
  if(kind==9)surface=mix(original.rgb,path,.52);
  if(tile.g>0.)surface*=vec3(.49,.52,.66);
 }else if(kind==2 || kind==8){
  surface=mix(original.rgb,sand,kind==2?.68:.34)*shade;
 }else if(kind==3){
  surface=texture(stone,atlas(vec2(0,1),fold(p/4.))).rgb*shade;
  if(tile.g>0.)surface*=vec3(.51,.56,.68);
 }else if(kind==4 || kind==7){
  vec2 pos=vec2(fold(p/4.).x,(tile.b+f.y)/3.);
  surface=texture(stone,atlas(vec2(1),pos)).rgb;
  if(kind==7)surface=mix(surface,vec3(.84,.88,.9),.25);
  surface*=.64+.27*sin(pos.y*3.14159);
 }else if(kind==5 || kind==6){
  vec2 pos=(tile.gb+f)/vec2(4.,3.);
  float variant=mod(floor((floor(p.x)-tile.g)/4.)+floor(p.y)-tile.b,2.);
  surface=texture(wall,atlas(vec2(float(kind-5),variant),pos)).rgb*shade;
 }else if(kind==10){
  surface+=vec3(.03,.14,.18)*pow(max(0.,sin(9.*p.x+4.*sin(p.y*5.+TIME)+TIME*1.2)),8.);
 }
 ALBEDO=surface;
}

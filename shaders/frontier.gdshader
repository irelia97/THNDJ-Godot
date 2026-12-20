shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sand: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stones: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D original: source_color, filter_linear;
uniform sampler2D kinds: filter_nearest, repeat_disable;
uniform vec2 dims;
uniform bool town;
uniform sampler2D height_map:filter_linear,repeat_disable;
uniform sampler2D rock:source_color,filter_linear_mipmap,repeat_enable;
float height_at(vec2 p){
 return texture(height_map,p/dims).r;
}

float road(vec2 p){
 return float(round(texture(kinds,(floor(p)+.5)/dims).r*255.)==2.);
}
// Sample only the red sandstone quadrant. Fade out mirror symmetry with a second scale.
vec3 sandstone(vec2 p){
 vec2 a=abs(mod(p+0.06*sin(p.yx*4.),2.)-1.);
 vec2 b=abs(mod(p*1.43+vec2(.52,.27),2.)-1.);
 return mix(texture(rock,.512+.476*a).rgb,texture(rock,.512+.476*b).rgb,.32);
}
void fragment(){
 vec2 p=UV*dims;
 float k=round(texture(kinds,UV).r*255.);
 vec3 base=texture(original,UV).rgb;
 vec2 q=p+.23*sin(p.yx*.76)+.12*sin(p*.39);
 vec3 dust=texture(sand,q/8.).rgb;
 vec3 dune=texture(sand,vec2(q.y,-q.x)/14.).rgb;
 float mottling=.5+.25*sin(p.x*.67+p.y*.31)+.25*sin(p.y*.83-p.x*.26);
 dust=mix(dust,dune,.66*mottling)*(.95+.10*mottling)*vec3(.95,1.04,1.26);
 vec3 street=texture(stones,p/6.7).rgb;
 if(town){
  vec2 a=p-.5+(dust.r-.58)*.36;
  vec2 f=smoothstep(vec2(.18),vec2(.82),fract(a));
  vec2 i=floor(a);
  float mask=mix(mix(road(i),road(i+vec2(1,0)),f.x),mix(road(i+vec2(0,1)),road(i+1.),f.x),f.y);
  vec3 color=mix(dust,street,smoothstep(.22,.77,mask)*(.98-.14*mottling));
  ALBEDO=k==3.?mix(base.b>base.g?color*.65:base,color,smoothstep(.76,.91,base.r)):color;
 }else{
  vec3 ground=dust*mix(vec3(1.),vec3(.95,.84,.72),texture(height_map,UV).b);
  vec2 at=p+vec2(dust.r-.68,dune.r-.65)*.32+.032*sin(p.yx*15.);
  float foot=height_at(at);
  float cap=height_at(at+vec2(.0,.64));
  float cover=max(max(foot,cap),height_at(at+vec2(.0,.32)));
  float shade=height_at(at-vec2(.31,.17));
  ground*=1.-.43*smoothstep(.19,.67,shade);
  if(cover>.27){
   vec2 h=at*vec2(.105,.18);
   vec3 coarse=sandstone(h);
   float grain=dot(coarse,vec3(.56,.35,.09));
   vec3 top=mix(dust,coarse*vec3(1.16,.89,.67),.19)*(.95+.13*grain);
   vec3 face=coarse*vec3(.84,.54,.36);
   vec3 raised=mix(face,top,smoothstep(.26,.8,cap));
   ground=mix(ground,raised,smoothstep(.27,.63,cover));
  }
  // The second map layer carries the oasis water autotile.
  float pool=texture(height_map,UV).g;
  if(pool>.12){
   float ripple=sin(p.y*24.+2.*sin(p.x*5.+TIME)+TIME*1.7);
   vec3 water=mix(vec3(.14,.51,.43),vec3(.018,.235,.267),pool);
   water+=vec3(.11,.14,.12)*smoothstep(.83,1.,ripple)*(.6+.4*sin(9.*p.x+TIME));
   ground=mix(ground,water,smoothstep(.32,.52,pool));
   ground+=vec3(.22,.23,.16)*(1.-smoothstep(.0,.09,abs(pool-.48)));
  }
  ALBEDO=ground;
 }
}

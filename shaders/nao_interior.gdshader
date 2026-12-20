shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool stockroom;
uniform sampler2D tiles:filter_nearest,repeat_disable;
uniform sampler2D stone:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D sand:source_color,filter_linear_mipmap,repeat_enable;
float kind(vec2 p){
 return round(texture(tiles,p/vec2(textureSize(tiles,0))).r*255.);
}
float outside(vec2 p){
 return float(kind(p)==0.);
}
void fragment(){
 vec2 p=UV*vec2(textureSize(tiles,0));
 vec2 f=fract(p);
 vec2 a=floor(p)+.5;
 float k=kind(p);
 vec3 grain=texture(sand,p/6.).rgb;
 vec3 block=texture(stone,p/6.).rgb;
 float v=dot(block,vec3(.32,.55,.13));
 vec3 floor_tex=vec3(.78,.57,.33)*(.19+v*1.42)+grain*.15;
 vec3 wall=vec3(.59,.34,.21)*(.26+v*1.23)+grain*.17;
 vec3 ink=vec3(.026,.045,.053);
 float border=min(min(f.x+outside(a-vec2(1,0)),1.-f.x+outside(a+vec2(1,0))),
                  min(f.y+outside(a-vec2(0,1)),1.-f.y+outside(a+vec2(0,1))));
 vec3 col=floor_tex;
 if(k==0.){
  col=mix(wall*.51,ink,smoothstep(.17,.24,border));
  col+=vec3(.71,.46,.19)*(1.-smoothstep(.02,.04,abs(border-.07)));
 }else if(k==2.){
  col=wall;
  if(kind(a+vec2(0,1))!=2. && f.y>.76){
   col*=.39+.19*sin(f.y*66.);
   if(abs(f.y-.8)<.023)col+=vec3(.47,.29,.09);
  }
 }else{
  if(k==3.){
   vec2 m=abs(fract(p*1.5)-.5);
   col=vec3(.37,.043,.048)*(.72+grain.r*.33);
   col+=vec3(.44,.26,.082)*(1.-smoothstep(.017,.044,abs(m.x+m.y-.36)));
  }
  if(kind(a-vec2(0,1))==2.)col*=.65+.35*smoothstep(0.,.56,f.y);
  if(kind(a-vec2(1,0))==2.)col*=.72+.28*smoothstep(0.,.41,f.x);
 }
 // Solid adobe cap behind the hanging textile in the two small shops.
 if(stockroom && k==0. && p.x>7. && p.x<12. && p.y>8. && p.y<11.){
  vec2 edge=min(p-vec2(7.,8.),vec2(12.,11.)-p);
  float rim=min(edge.x,edge.y);
  vec3 roof=wall*.73+grain*.1;
  roof*=.65+.35*smoothstep(.14,.45,rim);
  roof=mix(roof,floor_tex*1.1,1.-smoothstep(.08,.17,rim));
  col=roof;
 }
 ALBEDO=col;
}

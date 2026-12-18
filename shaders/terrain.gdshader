shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform sampler2D kinds:filter_nearest,repeat_disable;
uniform vec2 dims;
uniform float flow;
uniform float ripple;
uniform float density;
float category(vec2 uv){return floor(texture(kinds,uv).r*255.+.5);}
float hash(vec2 x){return fract(52.982*fract(dot(x,vec2(.06711,.00584))));}
void fragment(){
 vec3 c=texture(atlas,UV).rgb;
 float kind=category(UV);
 vec2 p=floor(UV*dims*32.);
 if(kind==1. && c.b>c.r*1.35 && c.g>c.r){
  float t=TIME*flow;
  float wave=sin(.27*p.y+t+.9*sin(p.x*.09+t*.38));
  vec2 uv=UV+ripple*vec2(wave,sin(p.x*.15-t)*.48)/(32.*dims);
  vec3 sample_c=texture(atlas,uv).rgb;
  if(category(uv)==1. && sample_c.b>sample_c.r*1.35 && sample_c.g>sample_c.r){
   float light=smoothstep(.95,1.,wave)*smoothstep(.35,.94,sin(.36*p.x-.27*t+p.y*.05));
   c=mix(c,sample_c,.72)+vec3(.13,.22,.24)*light;
  }
 }else if(kind>=2.){
  vec2 block=floor(p/16.);
  float r=hash(block);
  vec2 q=mod(p,16.)-floor(vec2(4.+8.*hash(block.yx+12.),4.+8.*hash(block+9.)));
  if(r<density && kind==2. && c.g>c.r && c.g>c.b){
   if((abs(q.x)==floor(-q.y*.7) && q.y<=0. && q.y>=-3.) || (q.x==0. && abs(q.y+2.)<=2.))
    c=mix(c,r<density*.6?vec3(.08,.24,.025):vec3(.64,.82,.14),.72);
   if(r<density*.19 && length(q+vec2(0.,4.))<1.5)c=q.y==-4. && q.x==0.?vec3(1.,.54,.03):mix(vec3(1.,.93,.74),vec3(.98,.36,.53),step(.5,hash(block+2.)));
  }else if(r<density && kind==3. && c.r>c.b && c.r>.09){
   if(length(q*vec2(.55,1.))<1.25 || (q.x==3. && q.y==2.))c*=q.y<0.?1.21:.78;
   if(r<density*.28 && abs(q.y-4.)<1. && abs(q.x+2.)<3.)c=mix(c,vec3(.24,.34,.06),.35);
  }
 }
 ALBEDO=c;
}
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float t;
uniform int kind;
float hash(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.103,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float fb(vec2 p){
 float v=0.;
 float amp=.55;
 for(int i=0;i<5;i++){
  v+=amp*noise(p);
  p=mat2(vec2(1.67,1.13),vec2(-1.13,1.67))*p+7.9;
  amp*=.51;
 }
 return v;
}
float band(float x,float width){return exp(-abs(x)/width);}
float pulse(float x){return step(0.,x)*exp(-max(0.,x)*6.);}
void fragment(){
 vec2 p=(UV*vec2(1280.,650.)-vec2(640.,460.))/320.;
 float a=smoothstep(0.,.85,t)*(1.-smoothstep(2.85,3.98,t));
 vec3 c=vec3(0.);
 float edge=smoothstep(0.,.13,min(UV.x,1.-UV.x))*smoothstep(0.,.11,1.-UV.y);
 if(kind==0){
  float flash=pulse(t-1.)+pulse(t-1.33)+pulse(t-1.66)+pulse(t-2.)+pulse(t-2.34)*1.5;
  float f=fb(p*vec2(2.1,4.)+vec2(t*.32,t*.13));
  float cloud=smoothstep(.28,.84,f)*smoothstep(.3,1.4,-p.y);
  c=vec3(.27,.47,1.)*(cloud*(.67+flash*2.)+flash*.19);
  c+=vec3(.32,.7,1.)*band(length(p*vec2(1.,3.)),.74)*flash;
 }else if(kind==1){
  float r=length(p*vec2(1.,4.));
  float f=fb(p*vec2(2.2,7.)+vec2(t*.5,t*.35));
  c=vec3(.19,.68,.92)*pow(f,2.)*band(p.y,.32)*2.3;
  c+=vec3(.47,.9,1.)*band(r-1.6*smoothstep(.2,1.55,t),.017)*.75;
 }else if(kind==2){
  float h=clamp(-p.y/1.42,0.,1.);
  float x=p.x-.18*sin(h*4.+t*3.)*h;
  float radius=.095+.9*pow(h,2.)+.09*noise(vec2(h*5.,t));
  float s=x/radius;
  float n=fb(vec2(s*1.9-t*3.,h*12.+s*.93-t*4.));
  float v=band(max(0.,abs(s)-.7),.28);
  c=mix(vec3(.16,.32,.54),vec3(.66,1.,.9),n)*v*pow(n,2.)*3.6;
  c+=vec3(.47,.87,1.)*band(abs(s)-.91,.055)*n;
  c*=smoothstep(-.1,.08,-p.y);
  c+=vec3(.38,.63,.7)*band(p.y,.09)*fb(p*4.+t)*band(x,.82)*2.;
 }else if(kind==3){
  vec2 q=p+vec2(0.,.5);
  q=mat2(vec2(.979,.205),vec2(-.205,.979))*q/max(.01,smoothstep(.04,1.18,t)*(1.-smoothstep(2.7,3.57,t)));
  float r=length(q);
  float theta=atan(q.y,q.x);
  vec2 disk=q*vec2(1.,4.8);
  float d=length(disk);
  float phi=atan(disk.y,disk.x);
  float n=fb(vec2(7.*d,2.*sin(phi+t*2.+d*3.))+vec2(-t*1.3,0.));
  float gas=smoothstep(.23,.49,d)*(1.-smoothstep(.57,1.84,d))*pow(n,2.)*3.;
  float rim=band(r-.402,.014)+band(r-.42,.095)*.65;
  float swirl=fb(vec2(13.*r,sin(theta*3.+r*8.+t*2.)*1.7)-t);
  c=vec3(.57,.24,1.)*(gas+swirl*band(r-.5,.23)*1.85);
  c+=vec3(1.,.64,.37)*(rim+band(d-.72,.025)*n+band(q.y,.022)*band(q.x,1.15)*1.5);
  c*=smoothstep(.36,.395,r);
  c+=vec3(.92,.82,1.)*pulse(t-3.54)*band(p.y+.5,.14)*2.;
 }else if(kind==4){
  vec2 q=p*vec2(1.3,3.3);
  float n=fb(q+vec2(-t*.44,t*.32));
  float v=fb(q*1.8+vec2(2.*n+t*.23,2.*n-t*.17));
  float m=band(p.y+.13+.18*sin(3.*p.x+t)+.3*(n-.5),.38);
  c=mix(vec3(.23,.035,.51),vec3(.91,.33,.58),v)*m*v*1.94;
  c+=vec3(.7,.26,.94)*band(v-.61,.04)*m*.37;
 }else{
  for(int i=0;i<3;i++){
   float j=float(i);
   float age=t-(.62+.86*j);
   vec2 q=p-vec2((j-1.)*.76,0.);
   float r=length(q*vec2(1.,3.3));
   float u=max(0.,age);
   float amp=step(0.,age)*exp(-u*2.)*(.8+j*.42);
   float f=fb(q*vec2(2.,4.)+vec2(0.,u*2.));
   float radius=(1.-exp(-4.*u))*(.84+.46*j);
   c+=vec3(1.,.34,.08)*amp*(band(r-radius,.034)+f*band(q.y+.14,.31)*band(q.x,.7)*2.);
   c+=vec3(1.,.75,.35)*amp*band(q.x,.21)*band(q.y,.57)*3.;
  }
 }
 float lum=max(max(c.r,c.g),c.b);
 COLOR=vec4(c/max(.001,lum),clamp(lum*a*edge,0.,1.));
}

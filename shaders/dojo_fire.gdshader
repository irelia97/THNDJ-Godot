shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float seed;
float rand2(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),mix(rand2(i+vec2(0,1)),rand2(i+vec2(1)),f.x),f.y);
}
void fragment(){
 float t=TIME*(.92+.14*sin(seed))+seed;
 vec2 p=vec2(UV.x-.5,.84-UV.y);
 float y=max(p.y,0.);
 vec2 q=vec2(p.x*9.+seed-y*1.3,y*4.-t*2.5);
 float curl=noise(q*.8+vec2(0,t*.75))-.5;
 q.x+=curl*(1.+3.*y);
 float flow=.54*noise(q)+.27*noise(q*2.3-t*.65)+.13*noise(q*5.4)+.06*noise(q*11.);
 float x=abs(p.x+.08*curl-y*.09);
 float fuel=.19+.17*noise(vec2(p.x*8.+seed,t*.85))-.94*x*x*1.8;
 float heat=fuel+.55*(flow-.5)-y-max(-p.y,0.)*5.;
 float edge=smoothstep(0.,.095,.5-abs(p.x))*smoothstep(0.,.13,UV.y);
 float core=smoothstep(-.045,.048,heat);
 vec3 flame=mix(vec3(.72,.038,.006),vec3(1.,.28,.009),smoothstep(-.05,.115,heat));
 flame=mix(flame,vec3(1.,.89,.17),smoothstep(.08,.224,heat));
 flame=mix(flame,vec3(1.,.99,.81),smoothstep(.22,.37,heat));
 float smoke=smoothstep(.22,.65,flow)*smoothstep(.09,.41,y)*(1.-smoothstep(.12,.5,x))*.72;
 float glow=exp(-dot(p*vec2(3.8,4.8),p*vec2(3.8,4.8)))*(.48+.28*curl);
 vec3 col=mix(vec3(.095,.068,.067),vec3(1.,.175,.012),glow/(glow+smoke+.001));
 col=mix(col,flame,core);
 vec2 s=vec2((p.x-.16*y)*39.+seed,p.y*13.-t*5.);
 float spark=step(.89,rand2(floor(s)))*(1.-smoothstep(.0,.24,length(fract(s)-.5)))*smoothstep(.08,.26,y)*(1.-smoothstep(.48,.8,y));
 ALBEDO=mix(col,vec3(1.,.79,.26),spark);
 ALPHA=edge*max(spark,max(core,smoke+glow));
}

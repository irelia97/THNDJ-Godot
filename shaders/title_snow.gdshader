shader_type canvas_item;
uniform float seconds;
uniform float spacing;
uniform float fall;
uniform float breeze;
uniform float opacity;
uniform float snow_cap;
uniform float snow_seed;
uniform float snow_cover;

vec3 seed(vec2 cell){
 vec3 a=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yxz+33.33);
 return fract((a.xxy+a.yzz)*a.zyx);
}
float flakes(vec2 p, float depth, float radius){
 float t=seconds*depth;
 float pitch=max(10.,spacing)*depth;
 vec2 drift=vec2(breeze*(t+1.75*sin(t*.53)),fall*t);
 vec2 grid=(p-drift)/pitch;
 vec3 rnd=seed(floor(grid)+depth*173.);
 float phase=t*(.55+rnd.y*.75)+rnd.x*6.283;
 vec2 d=(fract(grid)-.5-(rnd.xy-.5)*.46-.105*vec2(sin(phase),cos(phase*.74)))*pitch;
 float r=radius*(.52+.48*rnd.z);
 d.x*=1.15+.35*sin(phase);
 float edge=max(.35,fwidth(p.x)*.55);
 return (1.-smoothstep(r-edge,r+edge,length(d)))*(.46+.54*rnd.z);
}
float powder(vec2 point){
 vec2 cell=floor(point);
 vec2 f=smoothstep(vec2(0.),vec2(1.),fract(point));
 return mix(mix(seed(cell).x,seed(cell+vec2(1.,0.)).x,f.x),
            mix(seed(cell+vec2(0.,1.)).x,seed(cell+vec2(1.)).x,f.x),f.y);
}
void fragment(){
 vec2 p=UV*vec2(800.,600.);
 // Fixed to the painted ridges, independent of falling particles.
 if(snow_cap>0. && p.x<525. && p.y>1.){
  float depth=snow_cap*(.78+.16*sin(p.x*.22+p.y*.07)+.09*sin(p.x*.66)+.055*cos(p.x*1.56));
  float cap=0.;
  float lip=0.;
  for(int i=0;i<12;i++){
   float y=float(i)*.55-.65;
   vec3 edge=texture(TEXTURE,UV-vec2(0.,y/600.)).rgb;
   float rim=smoothstep(.735,.835,edge.r)*smoothstep(.095,.19,edge.r-edge.b);
   cap=max(cap,rim*(1.-smoothstep(depth-.75,depth,y)));
   lip=max(lip,rim*(1.-smoothstep(depth,depth+.85,y)));
  }
  vec3 base=texture(TEXTURE,UV+vec2(0.,1.7/600.)).rgb;
  float cloud=(1.-smoothstep(.68,.748,base.r))*(1.-smoothstep(.115,.21,base.r-base.b));
  vec2 q=p+vec2(snow_seed,3.7*snow_seed);
  float large=powder(q/vec2(14.,8.));
  float grain=powder(q/vec2(3.4,2.1));
  float dust=powder(q*1.25);
  float cover=large*.46+grain*.32+dust*.22+snow_cover*.4;
  float gaps=smoothstep(.48,.78,cover);
  float face=(1.-smoothstep(.678,.729,COLOR.r))*(1.-smoothstep(.108,.185,COLOR.r-COLOR.b));
  float spots=smoothstep(.77,.925,cover);
  float flecks=smoothstep(.81,.95,dust)*smoothstep(.26,.57,large);
  float patch=max(spots,flecks)*face;
  cap*=gaps;
  lip*=gaps;
  COLOR.rgb=mix(COLOR.rgb,vec3(.93,.96,1.),patch*.83);
  COLOR.rgb=mix(COLOR.rgb,vec3(.35,.445,.52),lip*cloud*.55);
  COLOR.rgb=mix(COLOR.rgb,vec3(.975,.985,1.),cap*cloud*.95);
 }
 float amount=.42*flakes(p,.68,.83)+.71*flakes(p,1.13,1.35)+.94*flakes(p,1.83,2.15);
 COLOR.rgb=mix(COLOR.rgb,vec3(1.,.997,.99),clamp(opacity*amount,0.,1.));
}

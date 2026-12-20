shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

float stroke(float d,float w) {
 float aa=max(.002,fwidth(d)*.6);
 return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x+.00001);
 vec3 gold=vec3(.84,.64,.31);
 if(COLOR.r<.03){
  // Inlaid brass, a lapis outer band and an eight-petal stone rosette.
  float edge=max(stroke(r-.946,.012),stroke(r-.787,.014));
  float petal=stroke(r-.50-.219*cos(8.*a),.017);
  float compass=stroke(r-.42-.23*cos(4.*a),.014);
  float star=length(vec2(r-.865,.38*sin(12.*a)));
  float studs=1.-smoothstep(.028,.055,star);
  float lines=max(max(petal,compass),max(stroke(r-.22,.022),edge));
  vec3 stone=mix(vec3(.54,.48,.7),vec3(.27,.28,.51),smoothstep(.76,.8,r));
  ALBEDO=mix(stone,gold,max(lines,studs));
  ALPHA=(1.-smoothstep(.948,.983,r))*(.27+.35*smoothstep(.76,.8,r)+.36*lines+.3*studs);
 }else{
  vec2 q=abs(p);
  float d=max(q.x,q.y);
  float hem=stroke(d-.92,.016)+stroke(d-.79,.013);
  float flower=stroke(r-.32-.13*cos(6.*a),.019);
  float motif=stroke(abs(fract(6.*p.x+.5)-.5)+abs(fract(5.*p.y+.5)-.5)-.32,.06);
  vec3 cloth=mix(vec3(.29,.095,.079),vec3(.58,.21,.14),smoothstep(.74,.81,d));
  ALBEDO=mix(cloth,gold,clamp(hem+.63*flower+.17*motif,0.,1.));
  ALPHA=.85*(1.-smoothstep(.95,.99,d));
 }
}

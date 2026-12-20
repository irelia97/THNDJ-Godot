shader_type spatial;
render_mode unshaded,cull_disabled,depth_prepass_alpha;
uniform sampler2D sheet:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D entrances:source_color,filter_linear_mipmap,repeat_disable;
uniform vec2 entry_motion=vec2(0.); // destination map ID, opening progress
uniform int kind;
uniform bool cold;
uniform float ward=1.;
uniform vec2 bounds;
varying vec2 map_pt;
void vertex(){
 map_pt=VERTEX.xz-vec2(0.,.6*VERTEX.y);
 float phase=COLOR.g*27.+TIME*1.32;
 float wind=sin(phase)+.46*sin(phase*1.84+map_pt.x*.6);
 if(kind==16 && (abs(COLOR.r-.0625)<.01 || abs(COLOR.r-.8125)<.01)){
  VERTEX.x+=wind*.034*(1.-UV.y);
 }
 if(kind==2 || kind==1 && COLOR.r<.49){
  VERTEX.x+=wind*(kind==2?.032:.015)*(1.-UV.y);
 }
}
void fragment(){
 if((kind==0 || kind==5) && (map_pt.x<0. || map_pt.y<0. || map_pt.x>bounds.x || map_pt.y>bounds.y))discard;
 float idx=round(COLOR.r*16.);
 vec2 q=UV*2.-1.;
 if(kind==0){
  float d=dot(q,q);
  if(idx>0.)d+=.075*sin(12.*q.x)*cos(14.*q.y);
  ALBEDO=vec3(.015,.08,.105);
  ALPHA=COLOR.b*(1.-smoothstep(.01,1.,d));
 }else{
  float n=(kind==1 || kind>=10)?4.:(kind==2 || kind==4 || kind==5 || kind==7?2.:1.);
  vec2 uv=(vec2(mod(idx,n),floor(idx/n))+mix(vec2(.003),vec2(.997),UV))/n;
  if(kind==2){
   vec2 f=UV;
   if(idx>=3. && idx<6.)f.y=mix(.05,.815,f.y);
   uv=(vec2(mod(idx,3.),floor(idx/3.))+f)/3.;
  }
  if(kind==5){
   // Lock both axes of the shopfront to the same scale. Absorb the
   // different building footprints in the tiled part of the roof.
   float top=idx<2.?.15:.145;
   float base=idx<2.?.882:.916;
   float eaves=idx==3.?.69:(idx==0.?.646:.61);
   float aspect=COLOR.b*4.;
   float split=1.-(base-eaves)*aspect;
   float v=UV.y<split?mix(top,eaves,UV.y/split):base-(1.-UV.y)/aspect;
   uv.y=(floor(idx*.5)+v)*.5;
  }
  if(kind==7 && idx<2.){
   // Stretch the bare supporting poles, keeping the awning above the vendor.
   float hem=idx==0.?.54:.43;
   float top_end=idx==0.?.38:.29;
   float row=UV.y<top_end?UV.y*hem/top_end:mix(hem,.57,clamp((UV.y-top_end)/(.62-top_end),0.,1.));
   if(UV.y>.62)row=mix(.57,1.,(UV.y-.62)/.38);
   uv.y=mix(.003,.997,row)*.5;
  }
  if(kind==7 && idx==2.)uv.y=mix(.588,.951,UV.y);
  if(kind==7 && idx==3.)uv.y=mix(.55,.941,UV.y);
  if(kind==9){
   if(idx==3.)uv=mix(vec2(.21,.085),vec2(.62,.355),vec2(UV.y,1.-UV.x));
   if(idx==0.)uv=mix(vec2(.001,.085),vec2(.999,.355),UV);
   if(idx==1.)uv=mix(vec2(.018,.41),vec2(.465,.98),UV);
   if(idx==2.)uv=mix(vec2(.478,.507),vec2(.99,.883),UV);
  }
  if(kind==8){
   uv=(vec2(mod(idx,3.),floor(idx/3.))+mix(vec2(.012),vec2(.988),UV))/vec2(3.,2.);
   if(idx==4.)uv.x=mix(.34,.62,UV.x);
   if(idx==5.)uv.x=mix(.65,.997,UV.x);
  }
  if(kind>=10)uv=(vec2(mod(idx,4.),floor(idx/4.))+mix(vec2(.014),vec2(.986),UV))*.25;
  if(kind==13 && idx==9.)uv.y=mix(.515,.706,UV.y);
  if(kind==15 || kind==19)uv=UV;
  if(kind==20)uv=(vec2(mod(idx,3.),floor(idx/3.))+mix(vec2(.005),vec2(.995),UV))/vec2(3.,2.);
  if(kind==18){
   // Individual sprites have different margins within the two rows.
   float col=mod(idx,3.);
   vec2 center=vec2(col==0.?286.:(col==1.?768.:1253.),idx<3.?251.:766.);
   uv=(center+(UV-.5)*vec2(276.,499.))/vec2(1536.,1024.);
  }
  if(kind==16 && COLOR.g<.42 && idx<8.)uv.x=(mod(idx,4.)+1.-mix(.014,.986,UV.x))*.25;
  // View along the rail. Only the leading bamboo post and lashings show.
  if(kind==11 && idx==9.)uv=(vec2(1.,2.)+mix(vec2(.351,.11),vec2(.454,.94),UV))*.25;
  // Work in atlas-cell coordinates so the rim, spout and bucket stay fixed.
  bool spring=kind==4 && idx==1.;
  bool well=kind==7 && idx==3.;
  vec2 f=fract(uv*2.);
  float ripple=0.;
  float jet=0.;
  float splash=0.;
  if(spring || well){
   float t=TIME+COLOR.g*9.;
   vec2 center=spring?vec2(.524,.577):vec2(.495,.445);
   vec2 radius=spring?vec2(.145,.057):vec2(.218,.122);
   vec2 v=(f-center)/radius;
   float r=length(v);
   float pool=1.-smoothstep(.75,1.,r);
   float wave=sin(r*16.-t*8.5+.45*sin(v.x*4.+t));
   float glint=sin(t*3.1+v.x*5.)*cos(v.y*7.-t*4.);
   uv+=pool*vec2(.0028*glint,.0024*wave);
   ripple=pool*(spring?.14:.065)*(wave+.63*glint);
   if(spring){
    float fall=clamp((f.y-.397)/.18,0.,1.);
    float line=.551-.023*(1.-pow(1.-fall,3.))+.002*sin(fall*14.-t*11.);
    float stream=(1.-smoothstep(.003,.012,abs(f.x-line)))*smoothstep(.395,.421,f.y)*(1.-smoothstep(.564,.58,f.y));
    jet=stream*(.36+.34*sin(fall*22.-t*20.));
    splash=(1.-smoothstep(.02,.34,r))*(.42+.26*sin(t*16.));
   }
  }
  vec4 c=texture(sheet,uv);
  if((kind==5 || kind==6) && COLOR.a>.05){
   float style=round(COLOR.a*8.)-1.;
   // Replace the whole opening, including the slats behind the old fabric.
   vec4 rect=idx==0.?vec4(.394,.644,.607,.858):vec4(.407,.686,.625,.890);
   if(idx==1.)rect=vec4(.336,.631,.632,.864);
   if(kind==6)rect=vec4(.399,.546,.599,.740);
   vec2 p=((kind==6?uv:f)-rect.xy)/(rect.zw-rect.xy);
   if(min(p.x,p.y)>=0. && max(p.x,p.y)<=1.){
    float side=p.x-.5;
    float amount=round(UV2.x)==entry_motion.x?entry_motion.y:0.;
    if(style<3.){
     // Lift the hem and gather the two panels away from the centre.
     p.y*=1.+amount*(1.3-abs(p.x-.5));
     p.x+=sign(.5-p.x)*amount*p.y*.19;
    }else{
     p.x=(p.x-.5*amount*sign(p.x-.5)-.5)/max(.04,1.-amount)+.5;
    }
    bool gap=p.y>1. || (p.x-.5)*side<0.;
    vec2 tile=vec2(mod(style,3.),floor(style/3.));
    vec2 sample_uv=(tile+mix(vec2(.016),vec2(.984),clamp(p,vec2(0.),vec2(1.))))/vec2(3.,2.);
    c=gap?vec4(.024,.011,.007,1.):textureLod(entrances,sample_uv,1.);
   }
  }
  if(spring || well)c.rgb+=vec3(.64,.93,1.)*(ripple+jet+splash);
  if(kind>=10 && kind!=14){
   c.rgb*=vec3(.91,.89,.87);
   if(cold)c.rgb=mix(c.rgb,vec3(.62,.84,1.12)*dot(c.rgb,vec3(.3,.55,.15))+.13,.81);
   if((kind==10 && idx==7.) || (kind==11 && idx<=1.)){
    c.rgb+=vec3(.12,.06,.01)*(.7+.28*sin(TIME*2.8+COLOR.g*17.));
   }
  }
  if(kind==16 && (idx==8. || idx==11. || idx==12.)){
   float pulse=.7+.3*sin(1.85*TIME+COLOR.g*5.);
   vec2 center=idx==8.?vec2(.5,.26):vec2(.5,.51);
   float light=1.-smoothstep(.015,.18,length(UV-center));
   c.rgb+=pulse*light*(idx==8.?vec3(.34,.21,.65):vec3(.62,.38,.12));
  }
  if(kind==9)c.rgb*=vec3(.84,.86,.87);
  if(kind==8)c.rgb*=vec3(.89,.87,.81);
  if(kind==5)c.rgb*=mix(vec3(.69,.76,.84),vec3(.94,.89,.75),COLOR.g);
  if(kind==6 && COLOR.b<.8)c.rgb=mix(c.rgb,mix(c.rgb*vec3(.62,.8,1.),vec3(.77,.84,.96),.43),ward);
  if(kind==2){
   c.a*=1.-smoothstep(.88,1.,max(abs(q.x),abs(q.y)));
   c.rgb*=vec3(.73+.4*COLOR.g,.98,1.14-.32*COLOR.g)*COLOR.b;
  }
  if(kind==14){
   float x=UV.x*6.283+sin(UV.y*6.+UV.x*13.)*.17+sin(UV.y*14.+UV.x*6.28)*.073;
   float grain=.91+.15*sin(x*8.+UV.y)+.08*sin(x*17.+UV.y*6.)+.04*cos(x*31.);
   vec2 bark=1.-abs(mod(vec2(UV.x*4.+.14*sin(x),UV.y*1.72+COLOR.g),2.)-1.);
   vec3 wood=texture(sheet,mix(vec2(.227,.351),vec2(.269,.412),bark)).rgb;
   vec3 moss=mix(vec3(.62,.87,.5),vec3(1.19,1.,.88),COLOR.b);
   c=vec4((wood*.79+vec3(.19,.132,.085))*moss*grain*(COLOR.r+.11)*mix(.64,.82,COLOR.g),1.);
  }
  if(kind==4 && idx==0.){
   float glow=1.-smoothstep(.0,.123,length(UV-vec2(.32,.5)));
   c.rgb+=vec3(.18,.109,.03)*glow*(.82+.18*sin(TIME*4.3));
  }
  if(c.a<.025)discard;
  ALPHA=smoothstep(.04,.94,c.a);
  ALBEDO=c.rgb*(.92+.12*COLOR.g);
 }
}


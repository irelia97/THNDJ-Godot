shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas:source_color,filter_linear,repeat_disable;
uniform sampler2D regions:filter_nearest,repeat_disable;
uniform sampler2D paint:source_color,filter_linear_mipmap,repeat_disable;
uniform bool outside;
uniform bool cold;
uniform bool quarry;
uniform bool island;
uniform sampler2D cliffs:source_color,filter_linear_mipmap,repeat_disable;

uniform sampler2D lamps:filter_linear,repeat_disable;
uniform sampler2D surfaces:source_color,filter_linear_mipmap,repeat_disable;
vec3 swatch(int i,vec2 pt){
 vec2 cell=vec2(float(i%3),float(i/3));
 vec2 uv=1.-abs(mod(pt,2.)-1.);
 return texture(surfaces,(cell+.019+.962*uv)/3.).rgb;
}
float random2(vec2 p){return fract(sin(dot(mod(p,99.),vec2(41.7,239.1)))*4375.7);}
float noise2(vec2 p){
 vec2 f=fract(p); f=f*f*(3.-2.*f);
 vec2 k=floor(p);
 return mix(mix(random2(k),random2(k+vec2(1.,0.)),f.x),mix(random2(k+vec2(0.,1.)),random2(k+1.),f.x),f.y);
}
vec3 tile(vec2 p,vec2 corner){
 vec2 uv=1.-abs(mod(p,2.)-1.);
 return texture(paint,.5*(corner+.016+.968*uv)).rgb;
}
float wetness(vec2 uv){
 vec3 base=texture(atlas,uv).rgb;
 return smoothstep(.13,.34,base.b-base.r);
}
float shore(vec2 p,vec2 dims){
 // Integrate a small disk of the original water mask to round tile corners.
 float n=noise2(p*3.8)+.46*noise2(p*11.);
 vec2 center=(p+.085*(n-.7))/dims;
 float w=wetness(center)*2.;
 for(int i=0;i<16;i++){
  float angle=float(i)*2.399963;
  w+=wetness(center+.105*sqrt(float(i)+1.)*vec2(cos(angle),sin(angle))/dims);
 }
 return smoothstep(.26,.74,w/18.+.08*(n-.68));
}
// Filter the legacy mask only, then paint a continuous world-space edge.
float green_at(vec2 uv){
 vec3 s=texture(atlas,uv).rgb;
 return smoothstep(.014,.115,s.g-s.r);
}
float verge(vec2 p,vec2 dims){
 float grain=noise2(7.*p)+.46*noise2(p*26.)-.73;
 vec2 uv=(p+grain*.13)/dims;
 float weight=green_at(uv)*2.;
 for(int i=0;i<8;i++){
  float t=2.399963*float(i);
  weight+=green_at(uv+vec2(cos(t),sin(t))*(.085+.024*float(i))/dims);
 }
 return smoothstep(.15,.85,weight*.1+.13*grain);
}
vec3 soil(vec2 cell,vec3 fallback){
 int t=int(round(texture(regions,(cell+.5)/vec2(textureSize(regions,0))).r*255.));
 if(island){
  if(t==73)return vec3(0.);
  // At a bridge end, extend the bank to the boards. Water still
  // continues under the long sides of the deck.
  if(t==65 && fallback.x>.99)return fallback;
  if(t==63 || t==65)return vec3(0.,0.,1.);
  // Diagonal corners share grass and stone, including across tile boundaries.
  int b=384+int(round(texture(regions,(cell+.5)/vec2(textureSize(regions,0))).b*255.));
  if(b==440 || b==444 || b==449 || b==451 || b==472 || b==476 || b==481 || b==483)return vec3(.5,.5,0.);
  if(t==44)return vec3(0.,1.,0.);
  if(t==43 || t==1 || t==58)return vec3(1.,0.,0.);
  return fallback;
 }
 if(t==1)return vec3(1.,0.,0.);
 if(t==34)return vec3(0.,1.,0.);
 if(t==49)return vec3(0.,0.,1.);
 return fallback;
}
// Cross-fade overlapping, untranslated-scale patches. Never mirror bedding
// planes or displace UVs along the cliff face.
vec3 rock_patch(vec2 grid,vec2 local){
 vec2 offset=vec2(random2(grid),random2(grid+37.))*.12;
 // Broad outcrops share a material, with occasional mossy or fractured seams.
 vec2 rock=step(vec2(.49),vec2(noise2(grid*.61),noise2(grid*.48+19.)));
 vec2 uv=(rock+.03+offset+local*.405)*.5;
 return textureLod(cliffs,uv,.65).rgb*vec3(.88,.92,.96);
}
vec3 island_rock(vec2 p){
 vec2 q=p*vec2(.225,.285);
 vec2 a=floor(q);
 vec2 f=fract(q);
 float seam=.19*(noise2(p*2.4)-.5);
 vec2 w=smoothstep(vec2(.26),vec2(.74),f+seam);
 return mix(mix(rock_patch(a,f+1.),rock_patch(a+vec2(1.,0.),f+vec2(0.,1.)),w.x),
            mix(rock_patch(a+vec2(0.,1.),f+vec2(1.,0.)),rock_patch(a+1.,f),w.x),w.y);
}

vec3 cascade(vec3 ground,vec2 p,int code){
 int lane=code%4;
 float x=fract(p.x)-(lane==1?.5:(lane==2?1.:0.));
 float width=lane==1?.5:1.;
 float y=fract(p.y);
 float grain=noise2(p*12.)-.5;
 float edge=abs(x)/width+.07*grain;
 bool cave=code>=32 || (code>=5 && code<=7);
 if(cave){
  if(code>=32)y-=1.;
  float arch=length(vec2(x/(width*.98),min(y-.12,0.)*1.6))+grain*.12;
  float rim=1.-smoothstep(.76,1.,arch);
  ground*=1.-.48*rim;
  vec3 hollow=mix(vec3(.018,.042,.043),vec3(.035,.25,.26),smoothstep(-.36,.22,y)*(.7+.35*grain));
  ground=mix(ground,hollow,rim*(1.-smoothstep(.24,.66,y)));
 }
 // Both sides of a river lip share one coordinate and one moving current.
 bool river=code>=9 && code<=15;
 if(river && code>=13)y-=1.;
 float bend=river?1.-smoothstep(-.63,.71,y):0.;
 float t=TIME*2.4;
 float streak=noise2(vec2(25.*(p.x-.29*x*bend)+grain*.42,1.6*p.y-t));
 float mist=noise2(vec2(p.x*12.,p.y*9.-t));
 float core=1.-smoothstep(.55,.9,edge+.08*streak);
 if(cave)core*=smoothstep(-.19,.26,y+.14*grain);
 if(code>=16 && code<32)core*=1.-smoothstep(.17,.81,y-.27*mist);
 vec3 stream=mix(vec3(.018,.22,.29),vec3(.64,.92,.96),smoothstep(.12,1.1,.83*streak+.28*mist+.19*edge));
 if(river){
  float lip=y-.18+.22*x*x+.085*grain+.075*(mist-.5);
  float curtain=smoothstep(-.33,.48,lip);
  float channel=1.-smoothstep(.69,.98,edge+.14*curtain);
  float drift=smoothstep(-.92,-.02,lip);
  float crest=1.-smoothstep(.015,.17,abs(lip));
  vec3 shallows=mix(vec3(.025,.29,.34),vec3(.26,.65,.66),streak);
  ground=mix(ground,shallows,channel*drift*(.32+.30*mist));
  core=mix(channel,core,smoothstep(.15,.82,y))*curtain;
  vec3 froth=vec3(.48,.69,.68)*crest*smoothstep(.19,.93,mist+.36*streak);
  ground+=froth*channel;
  stream+=froth;
 }
 vec3 result=mix(ground,stream,core);
 if(code>=16 && code<32){
  float spray=length(vec2(x/width,(y-.56)*2.3));
  result+=vec3(.47,.78,.83)*mist*(1.-smoothstep(.46,1.,spray+.24*grain));
 }
 return result;
}
// Use map coordinates to keep the timber grain and rails continuous.
vec3 climb(vec3 base,vec2 p,int part){
 vec2 f=fract(p);
 if(part>=63){
  // Two adjacent original tiles form one flight of worn stone steps.
  float x=f.x+float(part-63)-1.;
  float grit=noise2(p*52.);
  float wear=noise2(p*9.)-.5;
  float rise=p.y*2.+.12*wear+.054*(grit-.5)+.036*sin(6.*x);
  float course=floor(rise);
  float y=fract(rise);
  float rim=abs(x)+wear*.085+.022*grit;
  float joint=abs(fract(x*1.37+random2(vec2(course,7.))+.045*wear)-.5);
  float slab=random2(vec2(course,floor(x*1.37+random2(vec2(course,7.))+.045*wear+.5)));
  vec3 grain=island_rock(p*1.76+vec2(.37*course,.23*slab));
  float tone=dot(grain,vec3(.36,.51,.13));
  vec3 stone=mix(vec3(.35,.26,.18),vec3(.94,.8,.59),clamp(tone+.19*wear+.15*slab,.0,1.));
  float lip=.55+.045*wear;
  float tread=1.-smoothstep(lip-.02,lip+.03,y);
  vec3 step_color=stone*mix(vec3(.52,.43,.39),vec3(1.18,1.21,1.19),tread);
  step_color*=.64+.36*smoothstep(.0,.17,y);
  step_color+=vec3(.29,.235,.16)*(1.-smoothstep(.01,.065,abs(y-lip+.045)));
  step_color*=.6+.4*smoothstep(.002,.026,joint);
  step_color*=.88+.2*grit;
  float moss=smoothstep(.66,.97,rim+.33*wear+.1*grit);
  step_color=mix(step_color,vec3(.28,.35,.095)*(.48+grit)*(.5+.6*tread),.73*moss);
  return mix(step_color,base,smoothstep(.9,1.,rim));
 }
 float x=abs(f.x-.5);
 float rail=abs(x-.343);
 float end=part==60?f.y-.19:(part==62?.89-f.y:1.);
 float rung=abs(fract(p.y*2.+.10)-.5)*.5;
 float edge=min(max(rail-.066,-end),max(rung-.061,.06-end));
 float shape=max(edge,x-.41);
 float occlusion=1.-smoothstep(.0,.083,shape);
 vec3 wood=mix(vec3(.19,.066,.019),vec3(.75,.405,.116),noise2(p*vec2(65.,5.)));
 float t=(x-.343)*sign(f.x-.5);
 float join=1.-smoothstep(.055,.069,rail);
 wood*=mix((1.-rung*12.)*(1.-.48*smoothstep(.19,.29,x)),1.-abs(t+.017)*10.,join);
 wood+=vec3(.32,.21,.081)*(1.-smoothstep(.0,.015,abs(t+.037)))*join;
 float band=1.-smoothstep(.044,.06,rung);
 wood=mix(wood,vec3(.12,.063,.023)+vec3(.54,.33,.09)*(1.-rail*13.)*(.65+.3*cos(135.*p.y)),join*band);
 return mix(base*(1.-.65*occlusion),wood,1.-smoothstep(-.014,.003,shape));
}
void fragment(){
 vec2 dims=vec2(textureSize(regions,0));
 vec2 p=UV*dims;
 int k=int(round(texture(regions,UV).r*255.));
 bool sill=k>=100 && k<150;
 if(sill)k-=100;
 vec4 source=texture(atlas,UV);
 vec3 c=source.rgb;
 bool north_verge=k==71;
 if(north_verge)k=3;
 bool paved=k==13;
 if(paved)k=3;
 bool overlay=k==11 || k==12;
 if(overlay)k=k==11?1:3;
 float patchiness=noise2(p*.41)+.38*noise2(p*1.7);
 float bank=0.;
 vec3 beach=vec3(0.);
  vec3 grass=tile((p+vec2(.21*p.y,-.21*p.x))*.23,vec2(0.))*mix(vec3(.34,.64,.98),vec3(.89,1.02,.82),smoothstep(.18,1.24,patchiness));
 if(k>=1 && k<=4){
  vec3 sand=tile(p*.24,vec2(1.,0.))*vec3(.81,.91,.85);
  vec3 road=tile((p+vec2(.17*p.y,-.17*p.x))*.21,vec2(0.,1.))*vec3(.88,.96,1.03);
  float green=(k==2 || (k==3 && !paved && !overlay))?verge(p,dims):0.;

  if(north_verge){
   float edge=.27+.13*(noise2(p*7.)-.5)+.12*(noise2(p*26.)-.5);
   green=1.-smoothstep(edge-.1,edge+.1,fract(p.y));
  }
  if(k==1)c=grass;
  if(k==2)c=mix(sand,grass,green);
  if(k==3)c=(overlay || paved)?road:mix(road,grass,green);
  if(overlay){
   vec2 inset=.5*dims/vec2(textureSize(atlas,0));
   vec4 stamp=texture(atlas,(floor(p)+clamp(fract(p),inset,1.-inset))/dims);
   c=mix(c,stamp.rgb,stamp.a);
  }
  if(k==4){
   bank=shore(p,dims);
   beach=sand;
   c=sand;
  }
 }
 if(k==5 || k==4 && bank>0.){
  float t=TIME*.58;
  float sw=noise2(p*vec2(1.8,4.)+vec2(t*.4,t*.16));
  float band=sin(p.y*28.+sw*8.+t*2.6+sin(4.*p.x+t));
  vec3 water=mix(vec3(.038,.26,.39),vec3(.09,.65,.69),patchiness*.59+sw*.28);
  water+=vec3(.51,.77,.76)*smoothstep(.90,1.,band)*smoothstep(.48,.89,sw);
  float foam=smoothstep(.24,.53,bank)*(1.-smoothstep(.53,.82,bank));
  c=k==5?water*vec3(.72,.61,.69)+.08:mix(beach,water,bank)+vec3(.31,.42,.36)*foam*(.49+sw);
 }else if(k==6 || k==7){
  vec3 rock=tile(p*.28,vec2(0.,1.));
  c=mix(c,dot(rock,vec3(.29,.59,.12))*vec3(.72,.85,.94),.84);
  c*=.74+.29*patchiness;
 }else if(k>=8 && k<=10){
  vec3 planks=tile(p*vec2(.17,.21),vec2(1.));
  vec3 tone=k==9?vec3(.19,.56,1.26):vec3(1.,1.01,.94);
  if(k==10)tone=vec3(1.,1.17,1.42);
  c=mix(c,planks*tone,k==10?.35:.71);
  c*=.91+.13*patchiness;
 }
 if(k>=20){
  vec2 f=fract(p);

  vec3 wood=swatch(6,p*.32);
  if(k<=23){
   c=k<22?swatch(0,p*vec2(.41,.5)):swatch(1,p*.41)*.93;
   if((k%2==0 && f.y<.094)||(k%2==1 && f.y>.75))c=wood*.64;
   if(k%2==1 && abs(f.y-.75)<.027)c=wood*1.08;
   if(abs(fract(p.x/3.)-.5)>.475)c=wood*.63;
   c*=.81+.13*f.y;
  }else if(k==24 || k==25){
   vec2 q=k==24?p.yx:p;
   c=swatch(2,q*.58)*vec3(.95,1.02,1.13);
   if(abs(fract(q.y)-.5)>.456)c*=vec3(.43,.57,.49);
  }else if(k==26 || k==27 || k==28){
   c=tile(p*vec2(.18,.22),vec2(1.));
   if(k==26)c=mix(c,swatch(2,p*.48),.5)*vec3(.94,1.04,1.18);
   if(k==27)c=wood*vec3(.79,.86,.97);
   if(k==28)c*=vec3(1.,1.06,.98);
  }else if(k==29){
   c*=.7+.54*wood;
  }else if(k==30 || k==31){
   c=swatch(3,p*vec2(.27,.34))*vec3(.78,.87,.98);
   if(k==31)c*=.79;
  }else if(k==32){
   c=tile(p*vec2(.29,.47),vec2(1.))*.72;
   if(abs(fract(p.x/3.)-.5)>.47)c*=.66;
  }else if(k==33)c=mix(c,swatch(3,p*.42),.39);
  else if(k==34)c=swatch(5,p*.28)*1.16;
  else if(k==35)c=swatch(7,p*.25)*.86;
  else if(k==36)c=swatch(5,p*.31)*.89;
  else if(k==37 || k==38 || k==39){
   vec3 mat=k==37?swatch(4,p*.26):k==38?wood:swatch(5,p*.32);
   c=mix(c,c*(.54+1.53*mat),.86);
  }else if(k==40 || k==41){
   vec2 q=k==40?p:p.yx;
   c=swatch(5,p*.28)*1.16;
   if(fract(q.y*2.)<.49)c=swatch(6,q.yx*.41)*.82;
   float edge=abs(abs(fract(q.x)-.5)-.298);
   if(edge<.069)c=vec3(.18,.13,.08);
   if(edge<.035)c=vec3(.52,.51,.48)+.2*cos(edge*80.);
  }else if(k==42)c=vec3(0.);
  else if(k==43)c=mix(c,grass,smoothstep(.0,.07,c.g-c.r));
  else if(k==44)c=mix(c,swatch(7,p*.35),.67);
  else if(k==45){
   vec2 fall=vec2(p.x*9.+.28*noise2(p*2.),p.y*1.6-TIME*3.2);
   float foam=noise2(fall)+.27*noise2(fall*vec2(3.2,1.4))+.18*noise2(vec2(p.x*18.,TIME*.62));
   c=mix(vec3(.03,.18,.33),vec3(.79,.94,1.),smoothstep(.22,1.37,foam));
  }
  else if(k==46)c*=.69+.68*wood;
  else if(k==47)c=wood*.68;
  else if(k==48)c=swatch(8,p*.28)*.79;
  else if(k==49)c=tile(p*.24,vec2(1.,0.))*.83;
  else if(k==50)c=wood*.79;
  else if(k==51){
   float bank=smoothstep(.03,.19,c.b-c.r);
   float ripple=noise2(vec2(p.x*3.,p.y*14.-TIME*1.7));
   c=mix(swatch(4,p*.25)*.72,vec3(.05,.23,.36)+ripple*vec3(.06,.12,.16),bank);
  }
  else if(k==53)c=mix(swatch(5,p*.28)*1.16,tile(p*.25,vec2(1.,0.)),smoothstep(.16,.37,c.r-c.b));
  else if(k>=54 && k<=57){
   vec2 q=f;
   if(k==56 || k==57)q.x=1.-q.x;
   if(k==54 || k==56)q.y=1.-q.y;
   c=swatch(5,p*.28)*1.16;
   float d=length(q);
   if(fract(atan(q.y,q.x)*1.27)<.49 && d<.99)c=swatch(6,p*.3)*.82;
   float edge=abs(abs(d-.5)-.298);
   if(edge<.069)c=vec3(.18,.13,.08);
   if(edge<.035)c=vec3(.52,.51,.48)+.2*cos(edge*80.);
  }else if(k==58){
   float path=1.-verge(p,dims);
   c=mix(grass,tile(p*.25,vec2(1.,0.))*.81,path);
  }else if(k==59){
   // Map 030 rug: keep the surrounding wood continuous below the fringe.
   vec2 inset=vec2(4.78,1.28)-abs(p-vec2(16.,22.5));
   float depth=min(inset.x,inset.y);
   vec3 cloth=vec3(.34,.51,.62)*(.83+.3*noise2(p*48.));
   if(depth<.16)cloth*=.73;
   if(abs(depth-.055)<.017 || abs(depth-.18)<.013)cloth=vec3(.68,.74,.69);
   c=mix(wood*.68,cloth,smoothstep(-.02,.02,depth));
  }
  else if(k==72){
   float edge=.81+.09*noise2(p*6.);
   c=mix(swatch(5,p*.28)*1.16,c,smoothstep(edge-.075,edge+.065,f.y));
  }
  else if(k==69){
   c=dot(tile(p*.28,vec2(0.,1.)),vec3(.29,.59,.12))*vec3(.72,.85,.94)*(.79+.22*patchiness);
   if(f.y>.83)c*=vec3(.69,.74,.78);
   if(abs(f.y-.83)<.023)c*=1.38;
  }
  else if(k==60){
   c=dot(tile(p*.28,vec2(0.,1.)),vec3(.29,.59,.12))*vec3(.72,.85,.94);
   c*=.79+.22*patchiness;
  }else if(k==66){
   c=swatch(3,p*vec2(.27,.34))*vec3(.58,.67,.74);
   vec2 outlet=abs(f-vec2(.5,.35));
   if(outlet.x<.38 && outlet.y<.19)c*=.38;
   if(outlet.x<.41 && abs(outlet.y-.18)<.04)c=vec3(.22,.27,.31);
   if(f.y>.83)c=mix(c,vec3(.025,.12,.17),smoothstep(.83,1.,f.y));
  }else if(k==67 || k==68){
   float shade=k==67?.58:.84;
   c=swatch(5,p*.28)*shade*(.91+.16*noise2(p*3.));
  }else if(k==65){
   c=swatch(6,p*vec2(.35,1.1));
   float v=abs(fract(p.y*4.)-.5);
   c*=1.-v*.52;
   if(v>.45)c*=.38;
   float rim=abs(p.y-(p.y<40.?16.:67.));
   if(rim>.78)c=wood*.65;
   if(rim>.89 && fract(p.x*2.)<.15)c*=.42;
  }else if(k==64){
   float road=smoothstep(1.33,2.38,length(p-vec2(6.25,11.52))+.37*(noise2(p*5.)-.5));
   c=mix(grass,tile((p+vec2(.17*p.y,-.17*p.x))*.21,vec2(0.,1.))*vec3(.88,.96,1.03),road);
  }else if(k==62){
   c=swatch(6,p*vec2(.81,.5));
   float u=abs(f.x-.5);
   if(fract(p.y*5.)<.07)c*=.45;
   if(u>.411)c=wood*.54;
   if(length(vec2(u-.37,fract(p.y*5.)-.5)*vec2(1.,.2))<.018)c=vec3(.17,.16,.14);
  }


  if(sill && f.y>.82){
   c=wood*(f.y<.85?1.19:(f.y<.955?.67:.34));
  }
  if(cold && k<29)c=vec3(.42,.69,1.09)*dot(c,vec3(.25,.57,.18))+vec3(.024,.05,.14);
  if(k!=29)c*=.936+.11*patchiness;
 }
 if((quarry && (k==1 || k==34 || k==49)) || (island && (k==1 || k==43 || k==44 || k==63 || k==73))){
  vec2 q=p-.5+vec2(noise2(p*3.7)-.5,noise2(p.yx*4.2)-.5)*(island?.19:.44);
  vec2 a=floor(q);
  vec2 f=smoothstep(vec2(island?.0:.12),vec2(island?1.:.88),fract(q));
  vec3 base=soil(floor(p),vec3(0.));
  vec3 weights=mix(mix(soil(a,base),soil(a+vec2(1.,0.),base),f.x),
                   mix(soil(a+vec2(0.,1.),base),soil(a+1.,base),f.x),f.y);
  if(island){
   float bank=smoothstep(.19,.79,weights.z);
   vec2 current=p-vec2(.16,.48)*TIME;
   float wave=.66*noise2(current*vec2(2.2,5.1))+.34*noise2(current.yx*vec2(8.,3.)+TIME*.12);
   vec3 water=mix(vec3(.017,.12,.21),vec3(.05,.42,.48),wave);
   water+=vec3(.21,.34,.29)*smoothstep(.9,1.,sin(19.*p.y+5.*wave-TIME*2.))*wave;
   float edge=smoothstep(.09,.35,weights.z)*(1.-smoothstep(.46,.7,weights.z));
   vec3 ledge=island_rock(p)*(.74+.31*patchiness);
   int rock_id=384+int(round(texture(regions,UV).b*255.));
   vec2 local=fract(p);
   float slope=local.y+.15*(noise2(p*8.)-.5)+.063*(noise2(p*19.)-.5);
   float face=smoothstep(.41,.59,weights.y+.09*(noise2(p*9.)-.5));
   c=mix(grass,ledge,face);
   c*=1.-.24*face*(1.-smoothstep(.0,.38,slope))*(rock_id==458?1.:0.);
   c=mix(c,water,bank)+vec3(.33,.28,.15)*edge;
   float cover=dot(weights,vec3(1.));
   vec3 abyss=mix(vec3(.003,.008,.024),vec3(.026,.055,.11),noise2(p*.38+TIME*.012));
   c=mix(abyss,mix(ledge*.53,c,smoothstep(.48,.88,cover)),smoothstep(.18,.52,cover));
  }else c=grass*weights.x+swatch(5,p*.28)*1.16*weights.y+tile(p*.24,vec2(1.,0.))*.83*weights.z;
 }
 if(island){
  int flow=int(round(texture(regions,UV).g*255.));
  if(flow==0 && k==63){
   int next_flow=int(round(texture(regions,UV+vec2(0.,1./dims.y)).g*255.));
   if(next_flow>=9 && next_flow<=11)flow=next_flow+4;
  }
  if(flow>=60)c=climb(c,p,flow);
  else if(flow!=0)c=cascade(c,p,flow);
 }
 if(outside){
  vec2 drift=vec2(TIME*.085,TIME*.041);
  float light=noise2(p*.27+drift)+.28*noise2(p*1.24+drift*1.6);
  c*=mix(vec3(.7,.78,.91),vec3(1.13,1.09,.99),smoothstep(.26,.98,light));
 }
 float lit=texture(lamps,UV).r;
 if(k>=20 && k<=28)c*=mix(vec3(.83,.81,.84),vec3(1.06,.99,.92),lit);
 c+=(cold?vec3(.03,.068,.13):vec3(.12,.066,.012))*lit*(.93+.07*sin(2.2*TIME+p.y));
 ALBEDO=c;
}

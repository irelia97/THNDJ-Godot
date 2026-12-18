shader_type canvas_item;
varying vec2 glyph;
void vertex(){glyph=VERTEX;}
void fragment(){
 if(COLOR.g<.1 && COLOR.r>.8){
  vec2 q=glyph/185.;
  float facet=fract(q.x*.81+q.y*1.04);
  float vein=fract(q.x*1.38-q.y*1.65+.14);
  float l=.46+.22*sin(11.*q.x+4.*q.y)+.2*cos(q.y*9.-q.x*3.);
  l+=.16*step(.5,facet)-.12*step(.6,vein);
  l+=.08*fract(sin(dot(floor(glyph*.52),vec2(12.9898,78.233)))*43758.);
  vec3 ruby=mix(vec3(.19,.028,.045),vec3(.86,.068,.048),clamp(l,0.,1.));
  ruby=mix(ruby,vec3(1.,.74,.58),.62*(1.-smoothstep(.005,.033,abs(facet-.5))));
  COLOR.rgb=ruby;
 }
}

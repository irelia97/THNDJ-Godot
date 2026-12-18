shader_type canvas_item;
uniform float interval;
uniform float strength;
uniform float speed;
uniform vec2 origins[8];
uniform int point_count = 1;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 size=vec2(708.,600.);
 vec2 p=UV*size-vec2(460.,302.);
 float mask=1.-smoothstep(.905,.985,length(p/vec2(188.,236.)));
 vec2 delta=vec2(0.);
 float shine=0.;
 // Three overlapping rings, with a different origin for each new drop.
 float drops=TIME*3./max(.1,interval);
 for(int i=0;i<3;i++){
  float clock=(fract(drops)+float(i))/3.;
  float age=clock*interval;
  vec2 origin=origins[int(mod(floor(drops)-float(i),float(point_count)))];
  vec2 d=(p-origin)*vec2(1.,1.33);
  float r=length(d)/188.;
  float x=r-age*speed;
  float envelope=exp(-48.*(x+.115)*(x+.115))*smoothstep(0.,.35,age)*(1.-smoothstep(.15,1.,fract(clock)));
  float wave=sin(65.*x);
  delta+=d/max(length(d),1.)*wave*envelope;
  shine+=(pow(max(0.,cos(x*65.)),6.)*.39-.12*wave)*envelope;
 }
 vec4 src=texture(TEXTURE,UV+delta*mask*strength/size);
 src.rgb+=mask*(shine*vec3(.72,.94,1.)+delta.y*vec3(.04,.06,.07));
 COLOR=src*tint;
}

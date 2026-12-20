shader_type canvas_item;
uniform float strength;
uniform float drift;
float hash(vec2 p){return fract(sin(dot(p,vec2(37.1,91.7)))*4375.31);}
float noise(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 uv=UV;
 uv.y+=.08*uv.x+.026*sin(uv.x*7.+drift);
 vec2 p=uv*vec2(4.,10.)-vec2(drift,0.);
 float cloud=noise(p)*.58+noise(p*vec2(1.7,3.)-drift*.32)*.29+noise(p*vec2(3.,8.))*.13;
 float grain=smoothstep(.90,.99,noise(uv*vec2(230.,550.)-vec2(drift*85.,0.)));
 float ribbons=noise(uv*vec2(6.,62.)-vec2(drift*2.1,0.));
 float streak=smoothstep(.68,.9,ribbons)*smoothstep(.29,.7,cloud);
 float protect=mix(.44,1.,smoothstep(.055,.26,length((UV-.5)*vec2(1.45,1.))));
 float haze=.035+.41*smoothstep(.38,.82,cloud);
 vec3 sand=mix(vec3(.73,.406,.176),vec3(1.,.92,.66),smoothstep(.42,.86,ribbons)+.16*grain);
 COLOR=vec4(sand,strength*protect*min(.86,haze+streak*.51+grain*.57));
}

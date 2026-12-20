shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float star(vec2 p,float t){
 vec2 a=abs(p);
 return (1.-smoothstep(.0,.036,a.x*a.y*9.+dot(a,a)*.24))*t;
}
void fragment(){
 vec2 p=fract(UV*4.)-.5;
 float pulse=.5+.5*sin(TIME*4.7);
 float gleam=star(p+vec2(.04,.06),.35+.65*pulse)+star((p-vec2(.21,.09))*2.,1.-pulse)+star((p+vec2(.23,-.05))*2.6,pulse);
 float aura=exp(-dot(p,p)*21.)*(.43+.33*pulse);
 float shard=abs(p.x+.42*p.y)*1.55+abs(p.y-.14);
 float glass=(1.-smoothstep(.152,.166,shard));
 ALBEDO=mix(vec3(.05,.67,1.),vec3(1.),clamp(gleam*1.6+glass*(p.x<-.07?.88:.42),0.,1.));
 ALPHA=clamp(aura+glass+gleam,0.,1.);
}

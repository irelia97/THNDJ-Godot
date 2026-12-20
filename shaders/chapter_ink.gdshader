shader_type canvas_item;
varying float opacity;
void vertex(){
 opacity=COLOR.a;
}
void fragment(){
 float a=texture(TEXTURE,UV).a;
 float w=max(.055,fwidth(a)*.62);
 float fill=smoothstep(.49-w,.49+w,a);
 COLOR=vec4(mix(vec3(1.,.79,.49),vec3(1.,.988,.956),fill),opacity*(fill+.22*a*(1.-fill)));
}

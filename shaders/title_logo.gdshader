shader_type canvas_item;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 p=UV*vec2(641.,304.);
 float edge=smoothstep(289.,297.,p.x)*(1.-smoothstep(465.,489.,p.x));
 float mask=edge*smoothstep(177.,184.,p.y)*(1.-smoothstep(226.,238.,p.y));
 vec4 top=texture(TEXTURE,vec2(UV.x,177./304.));
 vec4 bottom=texture(TEXTURE,vec2(UV.x,236./304.));
 vec4 fill=mix(top,bottom,smoothstep(177.,236.,p.y));
 COLOR=mix(COLOR,tint*fill,mask);
}

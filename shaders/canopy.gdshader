shader_type spatial;
render_mode unshaded,cull_disabled,depth_prepass_alpha;
uniform sampler2D atlas:source_color,filter_nearest;
uniform float sway;
uniform float wind_speed;
uniform sampler2D foliage : filter_nearest, repeat_disable;
uniform vec2 dims;
void fragment(){
 vec4 t=texture(atlas,UV);
 if(texture(foliage,UV).r>.5){
  vec2 leaf_uv=UV;
  vec2 grid=UV*dims;
  float wind=sin(TIME*wind_speed+grid.y*.61+grid.x*.31);
  vec2 shifted=UV+vec2(wind*sway/dims.x,0.);
  vec4 leaf=texture(atlas,shifted);
  // Exclude trunk pixels and never sample a neighbouring building.
  float green=max(t.g-max(t.r,t.b),leaf.g-max(leaf.r,leaf.b));
  if(texture(foliage,shifted).r>.5 && green>.014 && (t.a<.1 || t.g>t.r) && (leaf.a<.1 || leaf.g>leaf.r)){
   t=leaf;
   leaf_uv=shifted;
  }
  if(t.g>max(t.r,t.b)+.014){
   float v=texture(foliage,leaf_uv).g;
   if(v>.87)t.rgb*=vec3(1.32,1.04,.77);
   else if(v>.63)t.rgb*=vec3(.74,1.06,1.65);
   else if(v>.37){
    vec2 p=floor(leaf_uv*dims*32.);
    vec2 b=floor(p/5.);
    float r=fract(52.982*fract(dot(b,vec2(.06711,.00584))));
    vec2 petal=abs(mod(p,5.)-2.);
    if(r<.13 && t.g>.18 && petal.x+petal.y<=1.){
     vec3 tint=petal.x+petal.y<.5?vec3(1.,.73,.21):vec3(1.,.48,.62);
     t.rgb=mix(t.rgb,tint,.87);
    }
   }else if(v>.12)t.rgb*=vec3(.83,.84,1.12);
  }
 }
 ALBEDO=t.rgb;
 ALPHA=t.a;
}

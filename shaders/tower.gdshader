shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap, repeat_disable;
uniform bool summit;
uniform bool crisis;

// Register the stone lip, seal and hatch independently of the cloud margins.
float register_y(float y){
 if(summit){
  if(y<.45)return y*.291/.45;
  if(y<.675)return mix(.291,.532,(y-.45)/.225);
  if(y<.8)return mix(.532,.733,(y-.675)/.125);
  return .733+(y-.8)*.95;
 }
 if(y<.185)return y;
 if(y<.25926)return mix(.185,.222,(y-.185)/.07426);
 if(y<.59259)return mix(.222,.59,(y-.25926)/.33333);
 return mix(.59,1.,(y-.59259)/.40741);
}

void fragment(){
 vec2 uv=vec2(UV.x,register_y(UV.y));
 vec3 base=texture(painting,uv).rgb;
 // Only refract the blue cloud banks. Keep the ladder and paving stationary.
 float blue=smoothstep(.008,.09,base.b-base.r);
 vec2 drift=.007*vec2(sin(13.*uv.y+TIME*.31),cos(12.*uv.x+TIME*.27));
 vec3 wisp=texture(painting,uv+drift).rgb;
 float cloud=blue*smoothstep(.008,.09,wisp.b-wisp.r);
 vec3 color=mix(base,wisp,.7*cloud);
 if(crisis){
  vec3 crimson=vec3(color.b*1.18,color.g*.33,color.r+.075*color.b);
  color=mix(color*vec3(1.,.54,.47),crimson,blue);
 }
 ALBEDO=color;
}

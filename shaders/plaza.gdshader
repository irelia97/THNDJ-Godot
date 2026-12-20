shader_type spatial;
render_mode unshaded;
uniform sampler2D plaza : source_color, filter_linear_mipmap;
uniform sampler2D garden : source_color, filter_linear_mipmap;
vec3 patch(vec3 base, vec2 uv, vec4 crop) {
 vec4 layer=texture(garden,(crop.xy+clamp(uv,vec2(0.),vec2(1.))*crop.zw)/vec2(1536.,1024.));
 if(any(lessThan(uv,vec2(0.))) || any(greaterThan(uv,vec2(1.)))) return base;
 return mix(base,layer.rgb,layer.a);
}
void fragment(){
 vec2 p=UV*vec2(35.,34.);
 vec3 c=texture(plaza,UV).rgb;
 // Restore sand under the larger original planting, feathering into the path.
 float d=length((p-vec2(6.75,13.35))/vec2(4.1,4.45));
 d=min(d,length((p-vec2(10.,16.1))/vec2(1.42,1.21)));
 vec2 sand=vec2(19.8,12.1)+abs(mod(p,vec2(3.3,4.5))-vec2(1.65,2.25));
 c=mix(c,texture(plaza,sand/vec2(35.,34.)).rgb,1.-smoothstep(1.,1.12,d));
 c=patch(c,(p-vec2(2.1,8.9))/vec2(9.2,8.3),vec4(270.,311.,956.,687.));
 vec4 wall=vec4(24.,94.,1488.,197.);
 c=patch(c,(p-vec2(4.93,-.08))/vec2(18.,3.24),wall);
 c=patch(c,(p-vec2(24.,11.76))/vec2(12.6,3.62),wall);
 ALBEDO=c;
}

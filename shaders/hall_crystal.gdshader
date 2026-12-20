shader_type spatial;
render_mode unshaded,cull_front,depth_draw_never;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform vec4 tint:source_color;
uniform float opacity=1.;
void vertex(){
 float a=TIME*1.23;
 VERTEX.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xz;
 VERTEX.y+=sin(TIME*1.85)*.091;
}
void fragment(){
 vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 float spec=pow(abs(dot(n,normalize(vec3(.42,.4,.87)))),11.);
 float edge=1.-smoothstep(.0,.032,min(UV.x,1.-UV.x));
 vec2 delta=n.xy*vec2(.004,.007)*(1.-.38*abs(n.z));
 vec3 behind=texture(scene,SCREEN_UV+delta).rgb;
 float facet=clamp(.53+.48*n.x+.27*n.y,.0,1.);
 float band=pow(max(0.,sin(13.*UV.y+TIME*1.6+n.x*3.)),16.);
 vec3 body=tint.rgb*(.19+.78*facet)+vec3(.025,.005,.09);
 ALBEDO=mix(body,behind*tint.rgb,.19)+vec3(.89,.94,1.)*(.77*spec+.55*edge+.42*pow(1.-UV.y,3.)+.11*band);
 ALPHA=opacity*(.84+.15*edge);
}

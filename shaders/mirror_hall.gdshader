shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D floor_map:source_color,filter_linear,repeat_disable;
void fragment(){
 vec2 dims=vec2(30.,35.);
 vec2 p=UV*dims;
 float x=min(p.x,31.-p.x);
 // Reuse unobstructed matching wall and floor courses under the separate props.
 if(x>=11.5 && x<14.5 && p.y>=17. && p.y<21.)p.x=15.+fract(p.x);
 if(x>=6. && x<7. && p.y>=22. && p.y<27.)p.x=9.+fract(p.x);
 if(x>=8. && x<9. && p.y>=26. && p.y<29.)p.x=10.+fract(p.x);
 vec4 t=texture(floor_map,p/dims);
 ALBEDO=t.rgb;
 ALPHA=t.a;
 ALPHA_SCISSOR_THRESHOLD=.55;
}

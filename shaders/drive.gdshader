shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D road : source_color, filter_linear_mipmap, repeat_disable;
uniform float drift;
void fragment(){
 float u=(UV.x*4800.+drift)/1255.;
 ALBEDO=texture(road,vec2(1.-abs(mod(u,2.)-1.),UV.y)).rgb;
}

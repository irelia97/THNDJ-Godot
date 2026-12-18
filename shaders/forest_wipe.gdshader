shader_type canvas_item;
render_mode blend_sub;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform float softness;
uniform float progress;
void fragment(){
 float edge=texture(mask_tex,SCREEN_UV).r;
 COLOR.a*=1.-smoothstep(edge,edge+softness,progress*(1.+softness));
}

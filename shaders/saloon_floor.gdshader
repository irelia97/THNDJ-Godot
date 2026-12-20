shader_type spatial;
render_mode unshaded;
uniform sampler2D hall : source_color, filter_linear_mipmap, repeat_disable;
void fragment(){
 vec2 p=UV*23.;
 // Shift the front wall and the bottom of the service counter together.
 float weight=smoothstep(13.55,13.76,p.x)*(1.-smoothstep(17.64,18.18,p.x));
 float drop=smoothstep(18.05,20.91,p.y)*(1.-smoothstep(21.15,22.92,p.y));
 p.y-=weight*drop*1.04;
 ALBEDO=texture(hall,p/23.).rgb;
}

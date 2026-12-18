shader_type canvas_item;
uniform sampler2D sc:hint_screen_texture, filter_linear_mipmap;
uniform float night;
uniform float scene_gray = 0.;
uniform float blur;
uniform float rays_strength;
uniform vec3 field_view;
uniform float vignette;
void fragment(){
 vec2 p=SCREEN_UV;
 float edge=smoothstep(.21,.54,abs(p.y-.49));
 vec3 c=textureLod(sc,p,edge*blur).rgb;
 vec2 ground=field_view.xy+(p-.5)*field_view.z*vec2(1.7777778,1.1661904);
 float x=ground.x/28.+.32*ground.y/18.37;
 float rays=pow(.5+.25*sin(x*29.)+.25*cos(x*52.),3.)*(.42+.25*cos(ground.y*.39)+.07*sin(TIME*.31));
 c=mix(c,c*vec3(.68,.82,1.12),night);
 c=c*vec3(1.04,1.,.94)+mix(vec3(1.,.87,.52),vec3(.41,.78,1.),night)*rays*rays_strength;
 c*=1.07-vignette*dot(p-.5,p-.5);
 c=mix(c,vec3(dot(c,vec3(.299,.587,.114))),scene_gray);
 COLOR=vec4(c,1.);
}

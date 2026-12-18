shader_type canvas_item;
render_mode unshaded;
uniform sampler2D mist : repeat_enable, filter_linear;
uniform vec2 offset;
uniform vec2 extent;
uniform float hue;
uniform float density;
void fragment(){
 vec4 tex=texture(mist,(UV*vec2(640.,480.)+offset)/extent);
 vec3 axis=normalize(vec3(1.));
 vec3 rgb=tex.rgb*cos(hue)+cross(axis,tex.rgb)*sin(hue)+axis*dot(axis,tex.rgb)*(1.-cos(hue));
 COLOR=vec4(clamp(rgb,vec3(0.),vec3(1.)),tex.a*density);
}

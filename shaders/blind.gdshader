shader_type canvas_item;
uniform bool closing;
uniform float softness;
uniform float progress;
void fragment(){
 float threshold=texture(TEXTURE,UV).r;
 float edge=progress*(1.0+softness);
 float reveal=smoothstep(threshold,threshold+softness,edge);
 COLOR=vec4(0.,0.,0.,closing ? reveal : 1.-reveal);
}

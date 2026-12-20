shader_type canvas_item;
render_mode unshaded;

void fragment() {
    vec3 source = COLOR.rgb;
    float y = dot(source, vec3(0.299, 0.587, 0.114));
    vec3 print_color = mix(vec3(0.155,0.091,0.063), vec3(1.0,0.92,0.715), y);
    print_color += vec3(0.13,0.062,0.0) * (4.0*y*(1.0-y));
    vec2 d = UV - 0.5;
    float edge = smoothstep(0.07,0.50,dot(d,d));
    vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
    float grain = fract(52.982 * fract(dot(pixel, vec2(0.06711,0.00584)))) - 0.5;
    COLOR.rgb = mix(print_color,source,0.22) * (1.0-0.23*edge) + grain*0.037;
}

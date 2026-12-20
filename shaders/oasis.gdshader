shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;

void fragment(){
 // Register the two banks to the 30 by 30 event grid. Fade the
 // displacement into the empty strip of sand above the palms.
 vec2 p=UV*1254.;
 float shift=mix(42.,19.,smoothstep(540.,1254.,p.y));
 p.y-=shift*smoothstep(0.,315.,p.y);
 p.x-=7.*smoothstep(60.,450.,p.x)*(1.-smoothstep(1100.,1254.,p.x));
 ALBEDO=texture(ground,p/1254.).rgb;
}

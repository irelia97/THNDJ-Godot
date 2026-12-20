extends RefCounted

# One entry per whole prop, anchored at its lowest source tile.
const PROPS={
 486:["edo",7,.5,1.,1.04,1.74],471:["beds",1,.5,.82,1.2,2.54],
 480:["wares",6,1.,.82,1.93,2.67],456:["furnish",12,1.5,.8,3.1,1.67],
 501:["wares",9,.5,.93,.96,.89],461:["rooms",12,.5,.86,1.16,1.45],
 454:["rooms",13,.5,.94,.91,.86],496:["edo",5,1.,.93,1.55,1.27],
 498:["wares",11,.5,.92,1.06,.88],429:["rooms",2,.5,1.,1.04,1.52],
 431:["furnish",9,.5,1.,1.12,1.97],427:["rooms",0,.5,.98,.92,.94],
 445:["scrolls",0,.5,.64,1.,1.73],447:["rooms",7,.5,.74,.83,1.33],
 485:["wares",0,.5,.93,1.05,2.17],487:["wares",1,.5,.93,1.05,2.17],
 500:["furnish",2,1.,.97,1.81,1.48],537:["rooms",10,1.,.86,2.,1.5],
 542:["rooms",5,.5,.98,1.28,2.28],565:["rooms",14,.5,.98,.92,1.38],
 567:["rooms",7,.5,.88,.88,1.42],483:["furnish",10,.5,.86,1.1,2.34],
 551:["rooms",15,.5,.97,.91,1.1],474:["wares",4,.5,.85,.88,1.91],
 476:["furnish",14,.5,.91,1.36,1.9]
}

static func build(art,g,ground):
 var info=g.interlude.detail.rooms[str(g.map_id)]
 var w=int(g.m.w)
 var h=int(g.m.h)
 for tile in g.m.tops:art.detail.cleaned[int(tile[0])]=1
 var mask=Image.create_from_data(w,h,false,Image.FORMAT_L8,PackedByteArray(info.kinds))
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/nao_interior.gdshader")
 mat.set_shader_parameter("stockroom",g.map_id in [41,42])
 mat.set_shader_parameter("tiles",ImageTexture.create_from_image(mask))
 mat.set_shader_parameter("stone",art.picture("nao_stone"))
 mat.set_shader_parameter("sand",art.picture("nao_sand"))
 ground.material_override=mat
 for item in info.props:
  var x=int(item[0])
  var y=int(item[1])
  var tile=int(item[2])
  if tile==494:
   # At the south wall the lower half of the MOD jar group is outside the room.
   var rows=2 if int(info.kinds[(y+1)*w+x]) in [1,3] else 1
   for j in rows:
    for i in 2:
     var foot=Vector2(x+i+.49,y+j+.96)
     art.quad("shadow",0,foot,.96,.36,.63)
     art.quad("wares",3,foot,.84,1.05)
  elif tile in [521,524]:
   for j in 9:
    var foot=Vector2(x+.5,y+.97-j*.31)
    art.quad("wares",7,foot,1.48,.51,.1,0.,.46+j*.04)
  elif PROPS.has(tile):
   var spec=PROPS[tile]
   if tile==456 and g.map_id==50:spec=["furnish",12,2.5,.9,4.75,1.92]
   if tile==474 and g.map_id==49:spec=["wares",4,.5,1.82,.88,1.7]
   assert(info.kinds[y*w+x]!=0,"Floating furnishing %s/%s/%s"%[g.map_id,x,y])
   var foot=Vector2(x+spec[2],y+spec[3])
   if tile not in [427,429,431,445,447]:art.quad("shadow",0,foot,spec[4]*1.22,.46,.65)
   art.quad(spec[0],spec[1],foot,spec[4],spec[5],1.,.48,.65)

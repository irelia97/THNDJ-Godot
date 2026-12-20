extends RefCounted
# RPG Maker pages select individual cells in a 4 x 4 atlas. Keep other
# cells available for page changes and cutscenes that reuse the same PNG.
const FALLEN={
 "c189-Down01.png":{2:0,3:1,13:2,14:3},
 "c190-Down02.png":{0:4},
 "c191-Down03.png":{13:5}
}
const TRAP="c180-Switch03.png"
const SEAL="c199-Support07.png"
const CRYSTAL="c198-Support06.png"
const FIRE="c184-Light01.png"
const ROCK="c182-Rock01.png"
const ORB="c183-Rock02.png"
const PROPS=[TRAP,SEAL,CRYSTAL,FIRE,ROCK,ORB]
var tiles={}
var textures={}

func handles(id,file):
 return (id==51 and FALLEN.has(file)) or (id>=51 and id<=73 and file in PROPS)

func tile(fallen,index):
 var key=index+10 if fallen else index
 if not tiles.has(key):
  var path="res://art/field/"+("fallen_cave" if fallen else "ruin_props")+".png"
  var src=preload("res://scripts/hd_image.gd").art(path)
  src.convert(Image.FORMAT_RGBA8)
  var side=src.get_width()/3
  var part=src.get_region(Rect2i(index%3*side,index/3*side,side,side))
  var data=part.get_data()
  var threshold=24 if fallen else [81,72,78,52,48,42,63,39,36][index]
  for i in range(3,data.size(),4):
   data[i]=clampi((int(data[i])-threshold)*255/(145 if index==0 else 235-threshold),0,255)
  part.set_data(side,side,false,Image.FORMAT_RGBA8,data)
  part.fix_alpha_edges()
  tiles[key]=part
 return tiles[key]

func sheet(file):
 if textures.has(file):return textures[file]
 var atlas=Image.load_from_file("res://assets/"+file)
 atlas.convert(Image.FORMAT_RGBA8)
 var logical=atlas.get_size()
 atlas.resize(logical.x*5,logical.y*5,Image.INTERPOLATE_NEAREST)
 var cell=atlas.get_size()/4
 var fallen=FALLEN.has(file)
 for i in 16:
  var index=-1
  if fallen:index=FALLEN[file].get(i,-1)
  elif file==ROCK:index=3
  elif file==ORB:index=4
  elif file==TRAP:index={0:0,4:1,8:2,12:2,2:5,6:5,10:5,14:5}.get(i,-1)
  elif file==CRYSTAL and i>=12:index=6
  elif file==SEAL and i<4:index=7
  elif file==FIRE and (i<4 or i in range(8,12)):index=8
  if index<0:continue
  var origin=Vector2i(i%4,i/4)*cell
  var part=tile(fallen,index).duplicate()
  var fit=cell
  var shift=Vector2i.ZERO
  if fallen:
   fit=Vector2i(cell.x,cell.y*3/4)
   shift.y=(cell.y-fit.y)/2
  elif index==5:
   # The retracted spikes show only their four sockets.
   if i==2:
    var sockets=Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
    var hole=tile(false,2).duplicate()
    hole.resize(55,42,Image.INTERPOLATE_LANCZOS)
    for x in [19,86]:
     for y in [27,91]:sockets.blit_rect(hole,Rect2i(0,0,55,42),Vector2i(x,y))
    part=sockets
  elif index==6:
   fit.x=cell.y
   shift.x=(cell.x-fit.x)/2
  elif index==8:
   var side=[130,148,158,143][i%4] if i<4 else [225,245,264,240][i%4]
   fit=Vector2i(side,side)
   shift=Vector2i((cell.x-side)/2,cell.y-side+side/8)
   if i%2:part.flip_x()
  elif index in [3,4]:
   fit=Vector2i(192,192)
   shift=Vector2i(-16,-16)
   for turn in i%4:part.rotate_90(CLOCKWISE)
  part.resize(fit.x,fit.y,Image.INTERPOLATE_LANCZOS)
  var box=Rect2i(Vector2i.ZERO,cell).intersection(Rect2i(shift,fit))
  atlas.fill_rect(Rect2i(origin,cell),Color.TRANSPARENT)
  atlas.blit_rect(part,Rect2i(box.position-shift,box.size),origin+box.position)
 atlas.fix_alpha_edges()
 atlas.generate_mipmaps()
 var result=ImageTexture.create_from_image(atlas)
 result.set_size_override(logical)
 textures[file]=result
 return result

func stage(node,file):
 var sprite=node.get_child(1)
 if file in [FIRE,CRYSTAL]:node.get_child(0).hide()
 if file==FIRE:sprite.set_meta("cave_flame",node.position.x*.3+node.position.z*.57)
 if not FALLEN.has(file) and file not in [TRAP,SEAL]:return
 node.get_child(0).hide()
 sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
 sprite.rotation.x=-PI/2
 sprite.pixel_size=.043 if FALLEN.has(file) else 1./32.
 sprite.position=Vector3(0,.037,0)


extends RefCounted

# MOD event pages use separate hues even for encounters with mixed troops.
const SLIME_HUES={"011/24/1":280,"011/25/1":280,"011/26/1":280,
 "013/4/1":290,"014/4/1":290,"015/7/1":240,"015/8/1":290,"015/9/1":290}

const PEOPLE={
 "c幽幽子.png":["director",0,32,48,44],

 "c香霖子.png":["ensemble",1,32,48,42],
 "c八云紫.png":["ensemble",2,32,48,45],
 "c黑衣人1.png":["ensemble",3,32,48,44],
 "c黑衣人2.png":["ensemble",4,32,48,44],
 "c通用-正太.png":["ensemble",5,32,48,36],
 "c日系-路人甲.png":["passers", 0, 32, 48, 43],
 "c日系-路人乙.png":["passers", 1, 32, 48, 43],
 "c日系-路人丙.png":["passers", 2, 32, 48, 43],
 "c日系-路人丁.png":["passers", 3, 32, 48, 43],
 "c日系-妹抖.png":["residents", 0, 32, 48, 43],
 "c日系-御姐.png":["residents", 1, 32, 48, 43],
 "c室江镇村长.png":["residents", 2, 32, 48, 43],
 "c日系-鞘子.png":["residents", 3, 32, 48, 43],
 "c剑道馆弟子1.png":["pupils", 0, 32, 48, 43],
 "c剑道馆弟子2.png":["pupils", 1, 32, 48, 43],
 "c剑道馆弟子3.png":["pupils", 2, 32, 48, 43],
 "c剑道馆弟子鞘子.png":["pupils", 3, 32, 48, 43],
 "c通用-洗衣.png":["granny",0,32,48,42],
 "c钓鱼人.png":["chores", 1, 48, 64, 39],
 "c扫地妹抖.png":["chores", 2, 32, 51, 44],
 "c贵族-LOLI3.png":["chores", 3, 32, 48, 41],
 "c日系-枪兵.png":["watch", 0, 64, 48, 45],
 "c剑道馆少女对战.png":["watch", 1, 90, 96, 44]
}
const REGIONS={
 "granny":[[[142,145,275,471],[673,145,275,471],[1205,145,275,471],[1743,145,275,471]]],
 "passers":[[[62, 12, 182, 299], [319, 15, 166, 293], [551, 16, 164, 292], [782, 18, 168, 290], [1016, 10, 175, 297]], [[83, 321, 136, 300], [308, 328, 170, 291], [561, 326, 136, 294], [778, 328, 171, 291], [1039, 320, 136, 299]], [[82, 633, 138, 299], [307, 638, 172, 292], [565, 639, 134, 292], [776, 640, 176, 291], [1038, 632, 139, 298]], [[83, 940, 136, 302], [310, 944, 168, 298], [558, 946, 141, 296], [784, 943, 165, 299], [1040, 941, 132, 301]]],
 "residents":[[[73, 6, 145, 302], [296, 9, 178, 297], [563, 9, 141, 299], [774, 9, 169, 297], [1032, 6, 141, 302]], [[67, 320, 158, 303], [294, 319, 184, 302], [556, 319, 155, 304], [776, 320, 176, 301], [1026, 321, 155, 301]], [[69, 630, 149, 296], [291, 631, 187, 293], [562, 632, 130, 293], [770, 632, 173, 292], [1036, 630, 140, 295]], [[65, 944, 162, 303], [301, 944, 182, 301], [556, 945, 147, 300], [781, 944, 173, 301], [1022, 944, 162, 302]]],
 "pupils":[[[94, 7, 144, 296], [317, 14, 171, 285], [561, 14, 144, 289], [768, 13, 174, 286], [1023, 9, 135, 293]], [[77, 325, 157, 286], [313, 326, 160, 283], [558, 327, 139, 285], [767, 330, 160, 280], [1018, 327, 155, 284]], [[62, 638, 180, 280], [315, 637, 170, 279], [558, 639, 151, 280], [768, 644, 169, 274], [1010, 637, 176, 281]], [[85, 947, 143, 279], [314, 948, 168, 276], [560, 949, 137, 277], [769, 949, 169, 274], [1030, 947, 136, 278]]],
 "chores":[[[89, 49, 149, 259], [402, 48, 148, 260], [715, 46, 149, 262], [1029, 49, 148, 259]], [[38, 374, 211, 208], [347, 374, 215, 208], [651, 372, 228, 209], [969, 374, 220, 208]], [[43, 646, 173, 267], [372, 646, 155, 265], [719, 646, 124, 267], [1040, 645, 160, 268]], [[90, 967, 133, 254], [405, 969, 130, 247], [722, 969, 126, 251], [1029, 969, 130, 250]]],
 "watch":[[[168, 72, 125, 258], [536, 73, 116, 258], [890, 74, 126, 256], [1242, 65, 135, 266]], [[87, 417, 259, 177], [449, 417, 263, 176], [813, 417, 263, 177], [1176, 417, 262, 176]], [[86, 729, 256, 179], [449, 729, 259, 178], [813, 729, 260, 178], [1175, 728, 258, 179]]]
}
const STRIDE={"c日系-妹抖.png":0,"c日系-鞘子.png":1,"c剑道馆弟子1.png":2,"c剑道馆弟子2.png":3}
# Cadence changes only which drawing is shown, never path speed or event timing.
const STRIDE_RATE={
 "c幽幽子.png":1.15,"c香霖子.png":.95,"c八云紫.png":1.12,
 "c黑衣人1.png":.84,"c黑衣人2.png":.86,"c通用-正太.png":1.24,
 "c室江镇村长.png":.76,"c日系-枪兵.png":.88,"c日系-妹抖.png":1.09,
 "c贵族-LOLI3.png":1.2,"c日系-御姐.png":.9,"c日系-鞘子.png":1.05,
 "c日系-路人甲.png":.98,"c日系-路人乙.png":.87,"c日系-路人丙.png":1.11,"c日系-路人丁.png":.93
}
func phase(sprite,frames):
 var rate=sprite.texture.get_meta("stride_rate",1.) if sprite.texture else 1.
 return int(frames*rate)%4

var walk=preload("res://scripts/party_walk.gd").new()
var textures={}
const FOES=["c小蜜蜂.png","c蜂后.png","c蝙蝠.png","c毛玉.png","c影牙巨龙.png","c冰霜巨龙.png","c坚甲兽.png","c鱼.png","c史莱姆.png","c蘑菇.png","c小幽灵.png","c暗影之眼.png","c拟态魔.png","c魔剑.png","c拟态门徒.png"]
func foe_sheet(file):
 if not textures.has(file):
  var im=Image.load_from_file("res://art/field/foes/"+file)
  var size=im.get_size()/4
  im.fix_alpha_edges()
  im.generate_mipmaps()
  var sheet=ImageTexture.create_from_image(im)
  sheet.set_size_override(size)
  textures[file]=sheet
 return textures[file]
var sources={}

# Keep RPG event indices and logical dimensions intact. Each cell has a common
# contact line so the artist's different margins cannot move the feet.
func sheet(name):
 if textures.has(name):return textures[name]
 if name in walk.ROWS:
  textures[name]=walk.build(name)
  return textures[name]
 var spec=PEOPLE[name]
 var group=spec[0]
 var row=spec[1]
 if not sources.has(group):
  var path="res://art/field/"+group+".png"
  var source=Image.load_from_file(path)
  source.convert(Image.FORMAT_RGBA8)
  sources[group]=source
 var frame=Vector2i(spec[2],spec[3])*5
 var atlas=Image.create(frame.x*4,frame.y*4,false,Image.FORMAT_RGBA8)
 var parts={}
 for i in 16:
  var dir=int(i/4)
  var phase=i%4
  var col=[0,[2,1,2,3][phase],[2,1,2,3][phase],4][dir]
  var source_row=row
  var height=spec[4]*5
  var mirror=dir==2
  var offset=0
  if group=="granny":
   col=phase
   mirror=false
  if group=="chores":
   if row<3:
    col=phase
    mirror=false
    if row==1:offset=-22
    if row==2:offset=[26,17,4,-23][phase]
   else:col=[0,2-phase%2,2-phase%2,3][dir]
  if group=="watch":
   if row==0:col=[0,1+phase%2,1+phase%2,3][dir]
   else:
    col=phase
    source_row=2 if dir==3 else 1
    mirror=false
  var steps=dir in [0,3] and phase%2==1 and STRIDE.has(name)
  if steps:
   if not sources.has("stride"):
    var stride=Image.load_from_file("res://art/field/stride.png")
    stride.convert(Image.FORMAT_RGBA8)
    sources.stride=stride
   col=0 if dir==0 else 2
   mirror=phase==3
  var hero=group=="ensemble"
  if hero or group=="director":
   col=[0,2,2,4][dir]+phase%2
   if dir in [0,3]:mirror=phase==3
  var key=10*source_row+col+(100 if steps else 0)
  var bounds
  if group=="ensemble":
   var x=[130,330,525,715,923,1125][col]
   var edges=[0,215,417,630,826,1034,1252]
   bounds=[x-90,edges[row],180,edges[row+1]-edges[row],x]
  elif group=="director":
   bounds=[col*362+16,22,335,635]
   # Keep the black sheath on the same side through front/back steps.
   if dir in [0,3]:mirror=false
  else:bounds=REGIONS[group][source_row][col]
  if not parts.has(key):
   var rect=Rect2i(bounds[0],bounds[1],bounds[2],bounds[3])
   if steps:
    var line=STRIDE[name]
    var top=[2,318,628,944,1254]
    rect=Rect2i(82 if col==0 else 667,top[line],200,top[line+1]-top[line]-2)
   var piece=sources["stride" if steps else group].get_region(rect)
   if group=="director" and col==0:
    piece=Image.load_from_file("res://art/field/director_stance.png")
    piece.convert(Image.FORMAT_RGBA8)
   if hero or group in ["granny","director"]:
    var pixels=piece.get_data()
    for j in range(3,pixels.size(),4):
     pixels[j]=clampi((int(pixels[j])-22)*255/213,0,255)
    piece.set_data(piece.get_width(),piece.get_height(),false,Image.FORMAT_RGBA8,pixels)
    piece.fix_alpha_edges()
   var width=mini(frame.x-4,roundi(float(height)*rect.size.x/rect.size.y))
   if name in ["c香霖子.png","c幽幽子.png"]:
    # The source cell includes side padding and a gap beneath the boots.
    piece=piece.get_region(piece.get_used_rect())
    width=mini(frame.x-4,roundi(height*1.05*piece.get_width()/piece.get_height()))
   piece.resize(width,height,Image.INTERPOLATE_LANCZOS)
   parts[key]=piece
  var part=parts[key]
  if mirror:
   part=part.duplicate()
   part.flip_x()
  if group=="director" and col==0:offset=-8
  var foot=frame.y-14
  if row==1 and group=="chores":foot=frame.y-36
  if group=="watch" and row==1:foot=frame.y-38
  if hero and name!="c香霖子.png":
   var pivot=roundi(float(bounds[4]-bounds[0])*part.get_width()/bounds[2])
   offset=part.get_width()/2-pivot
   if mirror:offset=-offset
  var pos=Vector2i(clampi((frame.x-part.get_width())/2+offset,0,frame.x-part.get_width()),foot-height)
  var origin=Vector2i(phase,dir)*frame
  atlas.blit_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),origin+pos)
 atlas.generate_mipmaps()
 var texture=ImageTexture.create_from_image(atlas)
 texture.set_size_override(frame*4/5)
 if STRIDE_RATE.has(name):texture.set_meta("stride_rate",STRIDE_RATE[name])
 textures[name]=texture
 return texture

# Mixed event sheets use RPG pattern indices, not actor IDs. Preserve unused cells.
const SCENES={
 "c妹红动作1.png":{0:0,1:1,2:0,3:1,4:2,5:6,6:6},
 "c辉夜动作1.png":{0:3,1:5,2:7,4:9,5:11,6:10,7:12,8:13,12:8},
 "c幽幽子动作.png":{3:14}
}
const CUTS=[
 [0,0,755,724,34,44],[755,0,700,724,34,44],[1455,0,717,724,34,44],
 [28,660,488,311,24,42],[574,534,389,455,32,41],[1054,534,389,455,32,41],
 [98,40,364,433,32,44],[524,220,463,236,19,42],[1082,40,363,433,32,41],
 [20,715,489,265,22,42],[548,515,466,488,40,45],[1060,515,466,488,40,45],
 [548,515,466,488,40,45],[1060,515,466,488,40,45],[33,8,421,533,46,47]
]
func scene_sheet(file,source):
 if textures.has(file):return textures[file]
 var im=source.get_image()
 im.convert(Image.FORMAT_RGBA8)
 var size=Vector2i(source.get_size())
 im.resize(size.x*5,size.y*5,Image.INTERPOLATE_NEAREST)
 var cell=im.get_size()/4
 for index in SCENES[file]:
  var k=SCENES[file][index]
  var name="awake78" if k<6 else ("rest78" if k<14 else "emotions")
  if k<3:name="sit78"
  if not sources.has(name):
   sources[name]=Image.load_from_file("res://art/field/"+name+".png")
   sources[name].convert(Image.FORMAT_RGBA8)
  var r=CUTS[k]
  var piece=sources[name].get_region(Rect2i(r[0],r[1],r[2],r[3]))
  if k<14:piece=walk.clean(piece)
  else:piece=piece.get_region(piece.get_used_rect())
  var height=5*r[4] if k==14 else mini(5*r[4],roundi((cell.x-4)*float(piece.get_height())/piece.get_width()))
  var width=roundi(height*float(piece.get_width())/piece.get_height())
  if k==14:width=mini(width,cell.x-2)
  piece.fix_alpha_edges()
  piece.resize(width,height,Image.INTERPOLATE_LANCZOS)
  if k<3:piece=walk.fit_head(piece,.58,.41)
  elif k in [4,5,6,8]:piece=walk.fit_head(piece,.51)
  elif k in [3,7,9]:
   # Single reclining figures run horizontally, with the head at either end.
   var right=k!=9
   piece.rotate_90(COUNTERCLOCKWISE if right else CLOCKWISE)
   piece=walk.fit_head(piece,.44)
   piece.rotate_90(CLOCKWISE if right else COUNTERCLOCKWISE)
  if k==6 and index==6:piece.flip_x()
  var at=Vector2i(index%4,int(index/4))*cell
  im.fill_rect(Rect2i(at,cell),Color.TRANSPARENT)
  im.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),at+Vector2i((cell.x-width)/2,5*r[5]-height))
 im.fix_alpha_edges()
 im.generate_mipmaps()
 var tex=ImageTexture.create_from_image(im)
 tex.set_size_override(size)
 textures[file]=tex
 return tex

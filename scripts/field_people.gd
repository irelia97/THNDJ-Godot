extends RefCounted

# MOD event pages use separate hues even for encounters with mixed troops.
const SLIME_HUES={"011/24/1":280,"011/25/1":280,"011/26/1":280,
 "013/4/1":290,"014/4/1":290,"015/7/1":240,"015/8/1":290,"015/9/1":290}

const CHAPTER_CAST=["tenshi","iku","meiling","mountain_oni"]
const PEOPLE={
 "c023-Gunner01.png":["locals",0,32,48,43],
 "c012-Lancer04.png":["locals",1,32,48,43],
 "c034-Mage02.png":["locals",2,32,48,43],
 "c通用-民女2.png":["locals",3,32,48,43],
 "c046-Grappler01.png":["locals",4,32,48,43],
 "c027-Cleric03.png":["locals",5,32,48,43],
 "c贵族-LOLI.png":["locals",6,32,48,36],
 "c魔兽哥斯拉.png":["specials",0,50,50,46],
 "c衣玖-哥斯拉.png":["specials",1,50,50,46],
 "c鬼神大.png":["onigami",0,64,96,91],
 "c汽车.png":["specials",3,160,160,146],
 "c衣玖.png":["iku",0,40,48,44],
 "c美铃.png":["meiling",0,36,48,43],
 "c勇仪.png":["mountain_oni",0,36,48,45],
 "c萃香.png":["mountain_oni",2,36,48,39],
 "c小萃香.png":["mountain_oni",2,24,32,27],
 "c双刀杰比西斯.png":["raiders",0,48,64,54],
 "c刀疤老大.png":["raiders",1,36,48,42],
 "c妖鬼亚洛尼洛.png":["raiders",2,56,80,68],
 "c蛇妖杜丽梅尔.png":["raiders",3,40,48,43],
 "c天子.png":["tenshi",0,32,48,44],
 "c001-Fighter01.png":["squarecast",1,32,48,43],
 "c通用-学生.png":["squarecast",2,32,48,42],
 "c梅莉.png":["salooncast",0,32,48,42],
 "c莲子.png":["renko_walk",0,32,48,44],
 "c134-Butler01.png":["salooncast",2,32,48,44],
 "c通用-侍者.png":["nao_folk",0,32,48,42],
 "c通用-民女1.png":["nao_folk",1,32,48,41],
 "c004-Fighter04.png":["nao_guard",0,32,48,45],
 "c005-Fighter05.png":["nao_guard",1,32,48,44],
 "c通用-民女.png":["nao_folk",2,32,48,42],
 "c013-Warrior01.png":["nao_guard",2,32,48,45],
 "c勇者猎人.png":["nao_hunter",0,32,48,43],
 "c008-Fighter08.png":["nao_hunter",1,32,48,42],
 "c日系-睡衣LOLI.png":["nao_hunter",2,32,48,35],

 "c香霖子.png":["ensemble",1,32,48,42],
 "c八云紫.png":["yukari/walk",0,32,48,45],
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
 "c香霖子.png":.95,"c八云紫.png":1.12,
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
const FOES=["c小蛇.png","c蝎子.png","c小蜜蜂.png","c蜂后.png","c蝙蝠.png","c毛玉.png","c影牙巨龙.png","c冰霜巨龙.png","c坚甲兽.png","c鱼.png","c史莱姆.png","c蘑菇.png","c小幽灵.png","c暗影之眼.png","c拟态魔.png","c魔剑.png","c拟态门徒.png"]
func frontier_source(group):
 if not sources.has(group):
  var source=preload("res://scripts/hd_image.gd").art("res://art/field/"+group+".png")
  source.convert(Image.FORMAT_RGBA8)
  sources[group]=source
 return sources[group]

const PLAZA_SPRITES={"c围观.png":0,"c围观2.png":1,"c热气球.png":2,"c349-热气球.png":2,"c137-BunnyGirl01.png":3}

func plaza_sheet(file,event_id=""):
 var idx=PLAZA_SPRITES[file]
 var right=idx==3 and event_id.get_slice("/",1)=="20"
 var key=file+"-right" if right else file
 if textures.has(key):return textures[key]
 var cell=[Vector2i(94,106),Vector2i(94,106),Vector2i(92,145),Vector2i(32,52)][idx]
 var art=frontier_source("plaza_ushers" if idx==3 else "crowd")
 var size=art.get_size()/Vector2i(2,1 if idx==3 else 2)
 var address=Vector2i(int(right),0) if idx==3 else Vector2i(idx%2,idx/2)
 var region=Rect2i(address*size,size)
 if idx==3:
  # Ignore near-transparent specks in the empty atlas margins.
  region=Rect2i(1137 if right else 312,60,326,780)
 var piece=art.get_region(region)
 piece=piece.get_region(piece.get_used_rect())
 var scale=minf((cell.x-2.)/piece.get_width(),(cell.y-3.)/piece.get_height())*3.
 piece.resize(roundi(piece.get_width()*scale),roundi(piece.get_height()*scale),Image.INTERPOLATE_LANCZOS)
 var out=Image.create(cell.x*12,cell.y*12,false,Image.FORMAT_RGBA8)
 for i in 16:
  var dest=Vector2i(i%4,i/4)*cell*3+Vector2i((cell.x*3-piece.get_width())/2,cell.y*3-piece.get_height()-6)
  out.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),dest)
 out.fix_alpha_edges()
 out.generate_mipmaps()
 var tex=ImageTexture.create_from_image(out)
 tex.set_size_override(cell*4)
 textures[key]=tex
 return tex

func beast_pose(snake,col,step):
 var source=frontier_source("viper" if snake else ("nao_beasts_step" if step else "nao_beasts"))
 var x=[0,535,1015,1536]
 var sprite=source.get_region(Rect2i(col*512,512*int(step),512,512) if snake else Rect2i(x[col],470,x[col+1]-x[col],554))
 var bytes=sprite.get_data()
 for j in range(3,bytes.size(),4):bytes[j]=clampi((int(bytes[j])-48)*255/207,0,255)
 sprite.set_data(sprite.get_width(),sprite.get_height(),false,Image.FORMAT_RGBA8,bytes)
 return sprite.get_region(sprite.get_used_rect())

func desert_beast(file):
 if textures.has(file):return textures[file]
 var snake=file.contains("小蛇")
 var field=file.begins_with("c")
 var edge=128 if snake else 256
 var out=Image.create(edge*4,edge*4,false,Image.FORMAT_RGBA8) if field else beast_pose(snake,0,false)
 if field:
  var scaled={}
  for d in 4:
   var col=[1,0,0,2][d]
   for step in 4:
    var key=2*col+step%2
    if not scaled.has(key):
     var pose=beast_pose(snake,col,step%2==1)
     var span=.87
     if snake and col!=0:span=.74 if step%2 else .82
     if not snake and col==0:span=.83
     var factor=edge*span/maxi(pose.get_width(),pose.get_height())
     pose.resize(roundi(pose.get_width()*factor),roundi(pose.get_height()*factor),Image.INTERPOLATE_LANCZOS)
     scaled[key]=pose
    var sprite=scaled[key]
    if d==1 or (d in [0,3] and step>=2):
     sprite=sprite.duplicate()
     sprite.flip_x()
    var w=sprite.get_width()
    var h=sprite.get_height()
    var at=Vector2i(edge*step+(edge-w)/2,edge*(d+1)-h-roundi(edge*.07))
    out.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),at)
 out.fix_alpha_edges()
 out.generate_mipmaps()
 var sheet=ImageTexture.create_from_image(out)
 if field:sheet.set_size_override(Vector2i(edge,edge))
 textures[file]=sheet
 return sheet

func foe_sheet(file):
 if file in ["c小蛇.png","c蝎子.png"]:return desert_beast(file)
 if not textures.has(file):
  var im=preload("res://scripts/hd_image.gd").art("res://art/field/foes/"+file)
  var size=im.get_size()/4
  im.fix_alpha_edges()
  im.generate_mipmaps()
  var sheet=ImageTexture.create_from_image(im)
  sheet.set_size_override(Vector2i(160,160) if file=="c暗影之眼.png" else size)
  textures[file]=sheet
 return textures[file]
var sources={}

# Keep RPG event indices and logical dimensions intact. Each cell has a common
# contact line so the artist's different margins cannot move the feet.
# Reuse the MOD violet palette on the skirt folds of each HD pose.
# Coordinates are local to a 418px source cell, before cropping or mirroring.
func yukari_palette(piece,row,col):
 var center=[250,627,1007][col]-418*col
 var start=[230,224,232][row]
 var hem=[359,349,337][row]
 for y in range(start,hem):
  for x in range(piece.get_width()):
   var c=piece.get_pixel(x,y)
   if c.a<.1:continue
   # The warm hair and fingers overlap the cool fabric. Leave them intact.
   var cool=smoothstep(-.115,-.035,c.b-c.r)
   if cool<=0.:continue
   var value=c.get_luminance()
   # Keep the cuff and boot leather outside the skirt palette.
   if row==0 and y<267 and abs(x-center)>26:continue
   if row==1:
    var wrist=center+[7,-1,-9][col]
    var edge=[249,241,242][col]-.34*abs(x-wrist)
    if abs(x-wrist)<25:cool*=smoothstep(edge-2,edge+2,y)
   if row==2 and y<256:continue
   if y>hem-38:cool*=smoothstep(.14,.38,value)
   var violet=Color("180e29").lerp(Color("572898"),minf(1.,value*1.35))
   violet=violet.lerp(Color("a776ed"),smoothstep(.74,1.,value))
   violet.a=c.a
   piece.set_pixel(x,y,c.lerp(violet,cool*.9*smoothstep(start,start+12,y)))

func sheet(name,first_meeting=false):
 var cache_key="merchant_first" if first_meeting else name
 if textures.has(cache_key):return textures[cache_key]
 if name in walk.ROWS:
  textures[name]=walk.build(name)
  return textures[name]
 var spec=PEOPLE[name]
 var group=spec[0]
 var row=spec[1]
 if not sources.has(group):
  var path="res://art/yukari/walk.png" if group=="yukari/walk" else "res://art/field/"+group+".png"
  var source=preload("res://scripts/hd_image.gd").art(path)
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
    var stride=preload("res://scripts/hd_image.gd").art("res://art/field/stride.png")
    stride.convert(Image.FORMAT_RGBA8)
    sources.stride=stride
   col=0 if dir==0 else 2
   mirror=phase==3
  var hero=group=="ensemble"
  if hero:
   col=[0,2,2,4][dir]+phase%2
   if dir in [0,3]:mirror=phase==3
  if group=="yukari/walk":
   source_row=[0,1,1,2][dir]
   col=[0,1,0,2][phase]
   if dir in [0,3]:
    col=phase%2
    mirror=phase==3
  var key=10*source_row+col+(100 if steps else 0)
  var bounds
  var atlas_key="stride" if steps else group
  if group=="locals":
   col=[0,1,1,2][dir]
   var edges=[0,253,507,761,1020,1275,1524,1774]
   var width=sources[group].get_width()/3
   bounds=[col*width,edges[row],width,edges[row+1]-edges[row]]
   key=row*3+col
  elif group=="onigami":
   col=[0,1,1,2][dir]
   mirror=dir==1 or (dir in [0,3] and phase==3)
   bounds=[418*col,418*(phase%2),418,418]
   key=10*(phase%2)+col
  elif group=="tenshi" and phase==3:
   # A full counter-stride keeps the sleeves, boots and skirt moving together.
   atlas_key="tenshi_step"
   col=[0,1,1,2][dir]
   var dim=frontier_source(atlas_key).get_size()
   bounds=[col*dim.x/3,0,dim.x/3,dim.y]
   mirror=dir in [0,2]
   key=100+col
  elif group in CHAPTER_CAST:
   col=[0,1,1,2][dir]
   source_row=row+phase%2
   var cuts={"tenshi":[0,418,836],"meiling":[0,418,836],"iku":[0,418,836],"mountain_oni":[0,362,715,1077,1448]}[group]
   var span=sources[group].get_width()/3
   bounds=[col*span,cuts[source_row],span,cuts[source_row+1]-cuts[source_row]]
   key=source_row*10+col
  elif group in ["specials","raiders"]:
   col=[0,1,1,2][dir]
   # Base profiles are mid-stride. The alternate profiles are planted.
   var alternate=group!="specials" and phase%2==int(col!=1)
   # The front-facing goblin must keep a blade in each hand.
   if group=="raiders" and row==0 and col==0:alternate=false
   if alternate:atlas_key=group+"_step"
   var dim=frontier_source(atlas_key).get_size()
   var breaks=[0,370,720,1080,1448]
   if group=="specials":breaks=[0,350,707,1086,1448]
   bounds=[col*dim.x/3,breaks[row],dim.x/3,breaks[row+1]-breaks[row]]
   if group=="specials" and row==3:
    var cuts=[0,342,741,dim.x]
    bounds[0]=cuts[col]
    bounds[2]=cuts[col+1]-cuts[col]
   key=row*10+col+(100 if alternate else 0)
  elif group=="renko_walk":
   col=[0,1+phase%2,1+phase%2,3][dir]
   key=col
   var size=sources[group].get_size()
   bounds=[col*size.x/4,0,size.x/4,size.y]
  elif group in ["salooncast","squarecast"] or group.begins_with("nao_"):
   col=[0,1+phase%2,1+phase%2,3][dir]
   var edge=[0,404,817,1254] if group=="nao_folk" else [0,412,826,1254]
   var walking=group not in ["salooncast","squarecast"] and dir in [0,3] and phase%2==1
   if walking:
    # Rear poses already alternate. Some front pairs were drawn with the
    # same leading boot. Keep the tray, shoulder bag and ponytail in place.
    if dir==0 and phase==3 and group in ["nao_guard","nao_hunter"]:
     mirror=not (group=="nao_hunter" and row==1)
    atlas_key=group+"_step"
    col=(2 if dir==3 else 0)+int(phase/2)
    edge=[0,417,834,1254]
   key=10*row+col+(100 if walking else 0)
   var size=frontier_source(atlas_key).get_size()
   bounds=[col*size.x/4,edge[row],size.x/4,edge[row+1]-edge[row]]
  elif group=="yukari/walk":
   bounds=[418*col,418*source_row,418,418]
  elif group=="ensemble":
   var x=[130,330,525,715,923,1125][col]
   var edges=[0,215,417,630,826,1034,1252]
   bounds=[x-90,edges[row],180,edges[row+1]-edges[row],x]
  else:bounds=REGIONS[group][source_row][col]
  if not parts.has(key):
   var rect=Rect2i(bounds[0],bounds[1],bounds[2],bounds[3])
   if steps:
    var line=STRIDE[name]
    var top=[2,318,628,944,1254]
    rect=Rect2i(82 if col==0 else 667,top[line],200,top[line+1]-top[line]-2)
   var piece=sources[atlas_key].get_region(rect)
   if first_meeting and col<4:
    if not sources.has("merchant_first"):
     var merchant=preload("res://scripts/hd_image.gd").art("res://art/battle/dojo_2.png")
     merchant.convert(Image.FORMAT_RGBA8)
     sources["merchant_first"]=merchant
    if col==2:
     # Keep the planted feet, using the same bare-eyed profile as the step.
     var profile=sources["merchant_first"].get_region(Rect2i(924,945,180,132))
     profile.resize(124,91,Image.INTERPOLATE_LANCZOS)
     piece.fill_rect(Rect2i(0,0,180,83),Color.TRANSPARENT)
     piece.blend_rect(profile,Rect2i(0,0,124,91),Vector2i(26,-3))
    else:
     var cell={0:Rect2i(152,950,148,292),1:Rect2i(550,946,150,298),3:Rect2i(927,945,173,297)}[col]
     piece=sources["merchant_first"].get_region(cell)
   if hero or group in CHAPTER_CAST or group in ["locals","onigami","specials","raiders","salooncast","renko_walk","squarecast"] or group.begins_with("nao_") or group in ["granny","yukari/walk"]:
    var pixels=piece.get_data()
    for j in range(3,pixels.size(),4):
     pixels[j]=clampi((int(pixels[j])-22)*255/213,0,255)
    piece.set_data(piece.get_width(),piece.get_height(),false,Image.FORMAT_RGBA8,pixels)
    piece.fix_alpha_edges()
   var width=mini(frame.x-4,roundi(float(height)*rect.size.x/rect.size.y))
   if group=="yukari/walk" and source_row!=1 and col==1:
    # Keep the planted shoe on its side of the centreline as the legs alternate.
    var sole_y=344 if source_row==0 else 329
    for sy in range(sole_y,piece.get_height()):
     var shift=roundi(12*smoothstep(sole_y,sole_y+18,sy))
     if shift>0:
      var strip=piece.get_region(Rect2i(shift,sy,418-shift,1))
      piece.blit_rect(strip,Rect2i(0,0,418-shift,1),Vector2i(0,sy))
   if group=="yukari/walk":
    yukari_palette(piece,source_row,col)
    var used=piece.get_used_rect()
    piece=piece.get_region(used)
    width=mini(frame.x-4,roundi(float(height)*used.size.x/used.size.y))
    var anchor=[250,627,1007][col]-bounds[0]
    offset=roundi((used.get_center().x-anchor)*float(width)/used.size.x)
    if mirror:offset=-offset
   if group in CHAPTER_CAST or group in ["locals","onigami","specials","raiders","salooncast","renko_walk","squarecast"] or group.begins_with("nao_"):
    piece=piece.get_region(piece.get_used_rect())
    width=mini(frame.x-4,roundi(height*float(piece.get_width())/piece.get_height()))
    piece.fix_alpha_edges()
    if dir==0 and phase==3 and ((group=="nao_hunter" and row==1) or (group=="nao_folk" and row==1)):
     var line=roundi(piece.get_height()*(.61 if group=="nao_hunter" else .78))
     var leg_box=Rect2i(0,line,piece.get_width(),piece.get_height()-line)
     var legs=piece.get_region(leg_box)
     legs.flip_x()
     piece.blit_rect(legs,Rect2i(Vector2i.ZERO,legs.get_size()),leg_box.position)
   if name=="c香霖子.png":
    # The source cell includes side padding and a gap beneath the boots.
    piece=piece.get_region(piece.get_used_rect())
    width=mini(frame.x-4,roundi(height*1.05*piece.get_width()/piece.get_height()))
   piece.resize(width,height,Image.INTERPOLATE_LANCZOS)
   parts[key]=piece
  var part=parts[key]
  if group in CHAPTER_CAST and atlas_key==group and phase==3 and dir in [0,3]:
   # Preserve the hat ribbon, hair part and horn when alternating feet.
   part=part.duplicate()
   var start=roundi(part.get_height()*.77)
   var box=Rect2i(0,start,part.get_width(),part.get_height()-start)
   var lower=part.get_region(box)
   lower.flip_x()
   part.blit_rect(lower,Rect2i(Vector2i.ZERO,lower.get_size()),box.position)
  if mirror:
   part=part.duplicate()
   part.flip_x()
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
 textures[cache_key]=texture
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
 [548,515,466,488,40,45],[1060,515,466,488,40,45],[150,616,310,632,44,44]
]
# The same pattern is reused by unrelated RPG events across chapters.
# Each override stores the source crop, displayed width and baseline.
const EVENT_POSES={
 61:["c妹红动作1.png","iku",{11:[0,836,418,418,26,45],7:[418,836,418,418,26,45]}],
 65:["c辉夜动作1.png","tenshi",{10:[0,836,448,418,49,44]}],
 67:["c辉夜动作1.png","meiling",{7:[0,836,418,418,48,44]}],
 72:["c辉夜动作1.png","bridge_cast",{8:[0,0,640,620,50,44],9:[640,0,607,620,44,44]}]
}
func scene_sheet(file,source,map_id=0):
 var event=EVENT_POSES.get(map_id)
 if event!=null and event[0]!=file:event=null
 var cache_key=file if event==null else file+str(map_id)
 if textures.has(cache_key):return textures[cache_key]
 var im=source.get_image()
 im.convert(Image.FORMAT_RGBA8)
 var size=Vector2i(source.get_size())
 im.resize(size.x*5,size.y*5,Image.INTERPOLATE_NEAREST)
 var cell=im.get_size()/4
 if event!=null:
  var atlas=frontier_source(event[1])
  for slot in event[2]:
   var spec=event[2][slot]
   var pose=atlas.get_region(Rect2i(spec[0],spec[1],spec[2],spec[3]))
   var pixels=pose.get_data()
   for j in range(3,pixels.size(),4):
    pixels[j]=clampi((int(pixels[j])-24)*255/211,0,255)
   pose.set_data(spec[2],spec[3],false,Image.FORMAT_RGBA8,pixels)
   pose=pose.get_region(pose.get_used_rect())
   var w=spec[4]*5
   var h=mini(spec[5]*5,roundi(w*float(pose.get_height())/pose.get_width()))
   pose.fix_alpha_edges()
   pose.resize(w,h,Image.INTERPOLATE_LANCZOS)
   var origin=Vector2i(slot%4,slot/4)*cell
   im.fill_rect(Rect2i(origin,cell),Color.TRANSPARENT)
   im.blit_rect(pose,Rect2i(0,0,w,h),origin+Vector2i((cell.x-w)/2,spec[5]*5-h))
 for index in SCENES[file] if event==null else []:
  var k=SCENES[file][index]
  var name="awake78" if k<6 else "rest78"
  if k<3:name="sit78"
  if k==14:name="director_ready"
  if not sources.has(name):
   var folder="res://art/battle/" if k==14 else "res://art/field/"
   sources[name]=preload("res://scripts/hd_image.gd").art(folder+name+".png")
   sources[name].convert(Image.FORMAT_RGBA8)
  var r=CUTS[k]
  var piece=sources[name].get_region(Rect2i(r[0],r[1],r[2],r[3]))
  if k in [10,11,12,13]:
   # Same projected body and ground for every blink. Only the eyelids change.
   if not sources.has("farewell"):
    sources.farewell=preload("res://scripts/hd_image.gd").art("res://art/field/farewell.png")
    sources.farewell.convert(Image.FORMAT_RGBA8)
   piece=sources.farewell.duplicate()
   if k==11:
    var shut=preload("res://scripts/hd_image.gd").art("res://art/field/farewell_closed.png")
    shut.convert(Image.FORMAT_RGBA8)
    for eyes in [Rect2i(540,641,92,74),Rect2i(657,593,83,65)]:
     piece.blit_rect(shut,eyes,eyes.position)
   piece=piece.get_region(Rect2i(70,10,1122,1180))
  elif k<14:piece=walk.clean(piece)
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
 textures[cache_key]=tex
 return tex

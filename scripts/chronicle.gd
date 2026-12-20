extends RefCounted

# Scene_Chronicle (315) lists unlocked titles in Tsubasa (316) order.
var catalog=[]
var rows=[]
var index=0
var top=0
var line=-1
var textures={}

func sync(g):
 if catalog.is_empty():
  catalog=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chronicle.json"))
 var cfg=ConfigFile.new()
 var path=g.SAVE+".chronicle"
 if FileAccess.file_exists(path) and cfg.load(path)!=OK:
  push_warning("无法读取次元之翼记录")
  return cfg
 var changed=false
 var titles=g.combat.state.get("titles",{})
 for row in catalog:
  if titles.get(row.id,false) and not cfg.has_section_key("titles",row.id):
   cfg.set_value("titles",row.id,true)
   changed=true
 if changed and cfg.save(path)!=OK:push_warning("无法保存次元之翼记录")
 return cfg

func open(g):
 var cfg=sync(g)
 rows=catalog.filter(func(row):return cfg.get_value("titles",row.id,false))
 index=0
 top=0
 line=-1
 g.menu("chronicle")
 g.audio(2200)

func key(g,k,step,ok):
 if k==KEY_ESCAPE:
  g.effect("cancel_se")
  if line>=0:line=-1
  else:
   g.mode="title"
   g.audio(int(g.media.audio.title))
  return
 if rows.is_empty():
  if ok:g.effect("buzzer_se")
  return
 if k in [KEY_Q,KEY_R]:step=4 if k==KEY_R else -4
 if line>=0:
  if ok or step:
   line=maxi(0,line+(1 if ok else step))
   if line>=rows[index].lines.size():line=-1
 elif step:
  index=posmod(index+step,rows.size())
  top=clampi(top,maxi(0,index-3),index)
  g.effect("cursor_se")
 elif ok:
  line=0
  g.effect("decision_se")

func texture(key):
 if not textures.has(key):
  var im=preload("res://scripts/hd_image.gd").art("res://art/chronicle/"+key+".png")
  im.generate_mipmaps()
  textures[key]=ImageTexture.create_from_image(im)
 return textures[key]

func banner(h,row,x,y):
 h.draw_polygon(PackedVector2Array([Vector2(x,y+15),Vector2(x+276,y+15),Vector2(x+259,y+54),Vector2(x+276,y+93),Vector2(x,y+93)]),
  PackedColorArray([Color("f6deb2"),Color("ffeaca"),Color("ddba87"),Color("eac489"),Color("f6deb2")]))
 h.draw_texture_rect_region(texture(row.banner),Rect2(x+8,y+10,224,89.6),Rect2(90,140,500,200))
 for j in row.roles.size():
  var tex=texture(row.roles[j])
  var cell=tex.get_size()/4.
  var size=cell*minf(76./cell.y,80./cell.x)
  h.draw_texture_rect_region(tex,Rect2(Vector2(1090-(row.roles.size()-1-j)*100,y+91)-Vector2(size.x*.5,size.y),size),Rect2(Vector2.ZERO,cell))

func draw(h):
 h.moon.backdrop()
 h.txt(84,80,"时代编年",42,h.PAPER,h.serif)
 h.txt(905,76,"次元之翼达成度　%d / 15"%rows.size(),22,h.GOLD)
 h.rule(84,102,1110)
 if rows.is_empty():
  h.skin.moon(640,286,35)
  h.txt(496,385,"尚未解锁次元之翼",36,h.GOLD,h.serif)
  h.txt(420,442,"在冒险中获得对应称号后，可在这里回顾番外剧情。",19,h.DIM)
  return
 var row=rows[index]
 if line>=0:
  banner(h,row,102,136)
  h.moon.plate(86,277,1108,325)
  h.txt(129,341,row.name+"　·　对白回顾",30,h.GOLD,h.serif)
  h.rule(129,370,1014)
  h.moon.body(row.lines[line],129,428,1014,25,4)
  h.txt(1010,570,"%d / %d"%[line+1,row.lines.size()],20,h.DIM)
  return
 for i in range(top,mini(rows.size(),top+4)):
  var y=123+(i-top)*112
  h.moon.plate(86,y,1108,103,index==i)
  if index==i:
   h.draw_texture_rect_region(texture("feather"),Rect2(65,y+32,62,46),Rect2(530,15,150,110))
  banner(h,rows[i],133,y-3)
 h.rule(86,590,1108)
 h.moon.body(row.desc,100,630,1080,21,3)

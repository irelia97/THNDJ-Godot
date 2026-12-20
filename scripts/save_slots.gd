extends RefCounted
# MOD 074/214. The original Godot manual and checkpoint files keep their names.
const LAST=500
const PAGE=10
const FACES=["","1","2","1","2","3"]
var current=-1
var seconds=0.
var index=2
var writing=false
var origin=""
var stamps={}
var recent=-1
var last_write=""
var first_free=2
var confirming=false
var deleting=false
var delete_hash=""
var preview_shot
var yes=false
var problem=""
var meta={}
var shot
var pending=""
var digits=""
var typed_at=0
var title_has_save=false
var legacy=false
var originals={}

func switch_source(g):
 legacy=not legacy
 digits=""
 if legacy:
  stamps={}
  var latest=-1
  for n in originals:
   stamps[n]=FileAccess.get_modified_time(originals[n])
   if latest<0 or stamps[n]>stamps[latest]:latest=n
  choose(g,maxi(latest,0))
 else:
  scan(g)
  choose(g,maxi(recent,0))

func original_state():
 if not originals.has(index):return {}
 return preload("res://scripts/ending_reader.gd").new().read(originals[index])

func original_preview(g):
 var s=original_state()
 if s.is_empty():
  problem="无法识别这份原版存档"
  return
 var stamp=Time.get_datetime_string_from_unix_time(stamps[index]+int(Time.get_time_zone_from_system().bias)*60,true)
 var t=s.seconds
 meta={"duration":"%02d:%02d:%02d"%[t/3600,t/60%60,t%60],"date":stamp.left(16).replace("-","/"),"party":[],"place":"原版存档  ·  只读","chapter":"可开启挑战模式" if g.difficulty.eligible(s) else "未满足挑战模式条件","round":s.game_round+1,"difficulty":g.difficulty.LABELS[g.difficulty.level(s)]+"模式"}
 var jpg=originals[index].get_basename()+".jpg"
 if FileAccess.file_exists(jpg):shot=decode_shot(Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(jpg)))

func path(g,n):
 match n:
  0:return g.SAVE+".auto"
  1:return g.SAVE+".quick"
  2:return g.SAVE
 return g.SAVE+".slot%03d"%n

func label(n):
 if n==0:return "自动存档"
 if n==1:return "快速存档"
 return "进度 %03d"%n

func scan(g):
 stamps.clear()
 recent=-1
 var base=g.SAVE.get_file()
 for file in DirAccess.get_files_at(g.SAVE.get_base_dir()):
  if not file.begins_with(base):continue
  var suffix=file.substr(base.length())
  var n={"":2,".auto":0,".quick":1}.get(suffix,-1)
  if suffix.begins_with(".slot") and suffix.length()==8 and suffix.right(3).is_valid_int():
   n=int(suffix.right(3))
   if n<3 or n>LAST:continue
  if n<0:continue
  var stamp=FileAccess.get_modified_time(path(g,n))
  stamps[n]=stamp
  if recent<0 or stamp>stamps[recent] or (stamp==stamps[recent] and path(g,n)==last_write):recent=n
 first_free=2
 while first_free<=LAST and stamps.has(first_free):first_free+=1
 if first_free>LAST:first_free=maxi(2,recent)
 title_has_save=recent>=0
 return title_has_save

func capture(g):
 if DisplayServer.get_name()=="headless" or not g.is_inside_tree():return ""
 # A checkpoint can be written while the incoming scene is behind a fade.
 # Render the map once offscreen, preserving all overlay visibility.
 var hidden=[]
 if g.world.visible:
  for layer in [g.cut,g.curtain,g.cinema,g.chapter,g.hud,g.controls,g.title,g.intro]:
   if layer.visible:
    hidden.append(layer)
    layer.hide()
  RenderingServer.force_draw(false)
 var image=g.get_viewport().get_texture().get_image()
 for layer in hidden:layer.show()
 if image==null or image.is_empty():return ""
 image.resize(640,360,Image.INTERPOLATE_LANCZOS)
 image.convert(Image.FORMAT_RGB8)
 return Marshalls.raw_to_base64(image.save_jpg_to_buffer(.88))

func metadata(g,picture):
 var team=[]
 for id in g.combat.members():
  team.append([id,g.combat.level(team.size())])
 return {"seconds":int(seconds),"party":team,"image":picture,"saved_at":Time.get_unix_time_from_system()}

func loaded(n,doc):
 current=n if n>=2 else -1
 seconds=0.
 if doc is Dictionary and doc.get("preview") is Dictionary:
  var t=doc.preview.get("seconds")
  if t is float or t is int:seconds=maxf(0.,t)
 pending=""
 shot=null
 confirming=false

func blocked(g):
 var s=g.combat.state
 return s.get("save_disabled",false) or s.get("variables",{}).get("400",0)>0 or g.passages.active or g.actions.waiting()

func quick(g,n):
 if blocked(g):
  g.notice=g.texts.ui("save_locked")
  g.until=g.clock+2.
  g.effect("buzzer_se")
  return
 if n<1:
  open(g,true)
  problem="首次保存请选择手动档位"
  return
 g.save_game(false,n)

func open(g,store):
 origin=g.mode
 legacy=false
 originals.clear()
 if origin=="difficulty":
  store=false
  var base=ProjectSettings.globalize_path("res://") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
  for folder in [base.path_join("save"),base.path_join("../东方年代记1.05 mod_8.13fix/save").simplify_path()]:
   for n in 101:
    var file=folder.path_join("Save%d.rxdata"%n)
    if FileAccess.file_exists(file):originals[n]=file
   if not originals.is_empty():break
 var locked=store and blocked(g)
 if locked:
  store=false
  g.effect("buzzer_se")
 if origin in ["field","end"]:pending=capture(g)
 if origin in ["title","difficulty"]:pending=""
 preview_shot=decode_shot(pending)
 scan(g)
 writing=store
 digits=""
 g.stop_repeat()
 g.controls.clear()
 g.mode="files"
 choose(g,first_free if writing else maxi(0,recent))
 if locked:problem=g.texts.ui("save_locked")

func last_slot():return 100 if legacy else LAST

func choose(g,n):
 index=clampi(n,0,last_slot())
 deleting=false
 confirming=false
 yes=false
 problem=""
 shot=null
 meta={}
 g.hud.queue_redraw()
 if not stamps.has(index):return
 if legacy:
  original_preview(g)
  return
 var store=preload("res://scripts/save_store.gd").new()
 var doc=store.parse(FileAccess.get_file_as_string(path(g,index)))
 var data=store.decode(g,doc)
 if data.is_empty():
  problem=store.error
  return
 var stage=int(data[0])
 var map=int(data[13]) if data[13]!=null else int(g.route[stage][0])
 var s=data[12] if data[12] is Dictionary else {}
 var p=doc.get("preview",{}) if doc is Dictionary else {}
 if not p is Dictionary:p={}
 var time=p.get("seconds")
 var duration="旧档未记录" if not (time is int or time is float) else "%02d:%02d:%02d"%[int(time)/3600,int(time)/60%60,int(time)%60]
 var stamp=Time.get_datetime_string_from_unix_time(stamps[index]+int(Time.get_time_zone_from_system().bias)*60,true)
 var players=[]
 if p.get("party") is Array:
  for row in p.party.slice(0,4):
   if row is Array and row.size()==2 and (row[0] is int or row[0] is float) and (row[1] is int or row[1] is float) and int(row[0]) in range(1,6):players.append([int(row[0]),int(row[1])])
 var rounds=s.get("game_round",0)
 var difficulty=g.difficulty.LABELS[g.difficulty.level(s)]+"模式"
 meta={"duration":duration,"date":stamp.left(16).replace("-","/"),"party":players,"chapter":g.texts.chapter(g.route[stage]),"place":g.texts.location(map,g.data.maps[str(map)].name),"round":int(rounds)+1 if rounds is float or rounds is int else 1,"difficulty":difficulty}
 shot=decode_shot(p.get("image",""))

func decode_shot(jpg):
 if jpg is String and jpg.length()>8 and jpg.length()<1000000 and jpg.begins_with("/9j/"):
  var im=Image.new()
  if im.load_jpg_from_buffer(Marshalls.base64_to_raw(jpg))==OK:return ImageTexture.create_from_image(im)
 return null

func close(g):
 if legacy:
  legacy=false
  scan(g)
 preview_shot=null
 g.stop_repeat()
 g.mode=origin
 shot=null
 confirming=false
 g.hud.queue_redraw()

func request_delete(g):
 if origin=="difficulty":return
 if not stamps.has(index):
  g.effect("buzzer_se")
  return
 delete_hash=FileAccess.get_sha256(path(g,index))
 if delete_hash=="":
  problem="无法访问存档"
  return
 deleting=true
 confirming=true
 yes=false
 digits=""
 g.stop_repeat()

func remove_selected(g):
 var file=path(g,index)
 var changed=FileAccess.get_sha256(file)!=delete_hash
 var removed=not changed and DirAccess.remove_absolute(file)==OK
 if removed:
  if current==index:current=-1
  if last_write==file:last_write=""
 scan(g)
 choose(g,index)
 if removed:
  g.effect("cancel_se")
  if origin=="title" and not title_has_save:g.title.choice=0
 else:
  problem="存档已变化，请重新确认" if changed else "删除失败，请检查文件权限"
  g.effect("buzzer_se")

func accept(g):
 if origin=="difficulty":
  var store=preload("res://scripts/save_store.gd").new()
  var file=path(g,index)
  if not stamps.has(index):
   problem="此档位为空，请选择通关档或二周目以上存档"
   g.effect("buzzer_se")
   return
  var state={}
  if legacy:state=original_state()
  else:
   var data=store.decode(g,store.parse(FileAccess.get_file_as_string(file)))
   if data.size()>12 and data[12] is Dictionary:state=data[12]
  if not g.difficulty.eligible(state):
   problem="此档不符合条件。需要非简单模式的完整通关档或二周目以上存档"
   g.effect("buzzer_se")
   return
  close(g)
  g.difficulty.begin(g,2)
  return
 if confirming and not yes:
  confirming=false
  deleting=false
  return
 if confirming and deleting:
  remove_selected(g)
  return
 if writing:
  if blocked(g):
   problem=g.texts.ui("save_locked")
   return
  if FileAccess.file_exists(path(g,index)) and not confirming:
   if meta.is_empty():
    problem="存档无法识别，已保留原文件"
    return
   confirming=true
   yes=false
   g.stop_repeat()
   return
  confirming=false
  if not g.save_game(false,index,pending):
   problem=g.notice
   return
  g.mode="end" if origin=="end" else "field"
  g.field_menu.page=""
  g.field_menu.archive_index=-1
  pending=""
  shot=null
  g.stop_repeat()
 else:
  if meta.is_empty():
   if problem=="":problem="这个存档是空的"
   g.effect("buzzer_se")
   return
  g.restore(false,index)
  if g.mode=="files":problem=g.notice
  else:
   g.field_menu.page=""
   g.field_menu.archive_index=-1

func key(g,k):
 g.hud.queue_redraw()
 if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z,KEY_E]:
  accept(g)
  return
 if k==KEY_ESCAPE:
  if confirming:
   confirming=false
   deleting=false
  else:close(g)
  return
 if confirming:
  if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:yes=not yes
  return
 if k in [KEY_DELETE,KEY_X] and origin!="difficulty":
  request_delete(g)
  return
 if k==KEY_TAB and origin=="difficulty" and not originals.is_empty():
  switch_source(g)
  return
 if k==KEY_TAB and origin not in ["title","difficulty"]:
  if not writing and blocked(g):
   problem=g.texts.ui("save_locked")
   return
  writing=not writing
  digits=""
  choose(g,first_free if writing else maxi(0,recent))
  return
 var dest=index
 if k>=KEY_0 and k<=KEY_9:
  var now=Time.get_ticks_msec()
  if now-typed_at>1100 or digits.length()>=3:digits=""
  typed_at=now
  digits+=str(k-KEY_0)
  dest=int(digits)
 else:
  digits=""
  match k:
   KEY_UP,KEY_W:dest=posmod(index-1,last_slot()+1)
   KEY_DOWN,KEY_S:dest=posmod(index+1,last_slot()+1)
   KEY_PAGEUP,KEY_LEFT,KEY_A,KEY_Q:dest-=PAGE
   KEY_PAGEDOWN,KEY_RIGHT,KEY_D,KEY_R:dest+=PAGE
   KEY_HOME:dest=0
   KEY_END:dest=LAST
   _:return
 choose(g,dest)
 g.effect("cursor_se")


func top():
 return mini(int(index/PAGE)*PAGE,last_slot()+1-PAGE)

func pointer(g,pos):
 if confirming:
  for i in 2:
   if Rect2(470+180*i,365,160,46).has_point(pos):
    yes=i==0
    key(g,KEY_ENTER)
  return
 if Rect2(30,22,264,54).has_point(pos) and origin=="difficulty":
  if legacy!=(pos.x>162):key(g,KEY_TAB)
  return
 if Rect2(30,22,264,54).has_point(pos) and origin not in ["title","difficulty"]:
  if writing!=(pos.x>162):key(g,KEY_TAB)
  return
 if Rect2(32,91,260,510).has_point(pos):
  var n=top()+int((pos.y-91)/51)
  if n==index:key(g,KEY_ENTER)
  else:choose(g,n)
 if Rect2(32,603,260,45).has_point(pos):key(g,KEY_LEFT if pos.x<162 else KEY_RIGHT)
 if Rect2(810,653,155,60).has_point(pos) and stamps.has(index):key(g,KEY_DELETE)
 if Rect2(970,653,148,60).has_point(pos):key(g,KEY_ENTER)
 if Rect2(1120,653,148,60).has_point(pos):key(g,KEY_ESCAPE)

func draw(h):
 var g=h.g
 h.moon.backdrop()
 h.box(0,0,1280,720,Color("07182c99"))
 var dark=Color("153551")
 var light=Color("bdeaff")
 h.draw_texture_rect(g.tex("save_scene.png"),Rect2(251,0,896,672),false)
 h.box(0,0,318,650,Color("0a1e33fa"))
 h.draw_line(Vector2(318,0),Vector2(318,650),Color("87aebd"),2.)
 for i in 2:
  if (origin=="title" or (origin=="difficulty" and originals.is_empty())) and i==1:continue
  var x=32+i*130
  if (writing or legacy)==(i==1):
   h.skin.ribbon(x,25,127,45,h.skin.red,true)
  h.draw_string(h.font,Vector2(x,55),(["高清版","原版"] if origin=="difficulty" else ["读取","存储"])[i],1,127,22,h.PAPER)
 h.rule(32,81,256)
 for j in PAGE:
  var n=top()+j
  var y=91+51*j
  var active=index==n
  h.draw_texture_rect(g.tex("save_row.png"),Rect2(30,y,254,48),false,Color(Color.WHITE,1. if active else (.83 if stamps.has(n) else .45)))
  if active:h.draw_texture_rect(g.tex("save_cursor.png"),Rect2(-64,y-31,625,110),false)
  var col=dark if active or stamps.has(n) else Color("eef6ff")
  h.draw_string(h.font,Vector2(48,y+31),label(n),1,166,19,col)
  if stamps.has(n):h.jewel(225,y+24,6,Color("883843") if active else dark)
 h.draw_string(h.font,Vector2(32,632),"‹       %03d – %03d       ›"%[top(),top()+PAGE-1],1,252,18,light)
 h.txt(386,53,"挑战起点" if origin=="difficulty" else "第一章",27,h.GOLD,h.serif)
 h.txt(386,84,label(index),18,light)
 var screen=Rect2(562,204,448,336)
 h.draw_rect(screen,Color("102743"))
 if not meta.is_empty():
  if shot:
   var size=shot.get_size()
   size*=minf(448./size.x,252./size.y)
   h.draw_texture_rect(shot,Rect2(screen.get_center()-size*.5,size),false)
  else:h.draw_string(h.font,Vector2(562,378),"旧档未记录截图",1,448,20,h.DIM)
  h.moon.fit(meta.place,580,232,411,19,h.PAPER)
  h.moon.fit(meta.chapter,580,526,411,18,light)
  h.draw_string(h.font,Vector2(969,44),"游戏时长",1,137,15,dark)
  h.draw_string(h.font,Vector2(969,74),meta.duration,1,137,19,dark)
  h.draw_string(h.font,Vector2(902,141),meta.date,1,306,20,h.PAPER)
  h.draw_string(h.font,Vector2(972,609),"第 %d 周目   ·   %s"%[meta.round,meta.difficulty],1,275,19,light)
  var centers=[Vector2(794,124),Vector2(1091,377),Vector2(792,614),Vector2(482,371)]
  for i in meta.party.size():
   var unit=meta.party[i]
   var p=centers[i]
   h.art("save_"+FACES[unit[0]]+".png",p.x-42,p.y-42,84,84)
   var baseline=18 if i==2 else 27
   h.box(p.x-35,p.y+baseline,70,23,Color("122441ec"))
   h.draw_string(h.font,p+Vector2(-35,baseline+18),"Lv. %d"%unit[1],1,70,16,h.PAPER)
 elif writing and preview_shot and not stamps.has(index):
  h.draw_texture_rect(preview_shot,Rect2(562,246,448,252),false)
  h.moon.fit("当前画面",580,232,411,19,h.PAPER)
  h.moon.fit("空档位  ·  确认保存到这里",580,526,411,18,light)
 else:
  h.skin.moon(786,340,46)
  h.draw_string(h.font,Vector2(562,432),"无法读取存档" if stamps.has(index) else "这个存档是空的",1,448,22,h.DIM)
 h.box(0,653,1280,67,Color("071524"))
 var hint="↑↓ 选择    ←→ 翻页    数字 跳转"
 if origin not in ["title","difficulty"]:hint+="    Tab 切换存读"
 if writing:hint+="    野外 F5 保存当前档    F8 快速存档"
 if origin=="difficulty":
  hint="请选择非简单模式的完整通关档或二周目以上存档"
  if not originals.is_empty() and not g.controls.touch:hint+="    Tab 切换版本"
 h.moon.fit(problem if problem!="" else hint,41,693,755,17,Color("ffbf91") if problem!="" else light)
 if stamps.has(index) and origin!="difficulty":
  h.moon.fit("删除" if g.controls.touch else ("X  删除" if g.controls.pad else "Del  删除"),828,693,133,17,Color("ff9d99"))
 h.moon.fit("确定" if g.controls.touch else "Enter  确定",984,693,133,17,h.GOLD)
 h.moon.fit("返回" if g.controls.touch else "Esc  返回",1132,693,134,17,h.DIM)
 if confirming:
  h.box(0,0,1280,720,Color("040815b8"))
  h.moon.plate(375,251,530,199,true)
  var action="删除" if deleting else "覆盖"
  h.draw_string(h.font,Vector2(381,310),"确定要"+action+"「"+label(index)+"」吗？",1,518,24,h.PAPER)
  if deleting:h.draw_string(h.font,Vector2(381,343),"存档和截图将一并删除，无法撤销",1,518,17,Color("ffb39e"))
  for i in 2:
   var x=470+i*180
   if yes==(i==0):h.skin.ribbon(x,365,160,46,h.skin.red,true)
   h.draw_string(h.font,Vector2(x,396),[action,"取消"][i],1,160,21,h.PAPER)


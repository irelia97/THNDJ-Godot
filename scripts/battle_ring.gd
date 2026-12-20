extends RefCounted
var decor=preload("res://scripts/moon_ornament.gd").new()
var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://art/battle/layout.json"))
var atlas
var early_atlas
# Atlas pixels: align eye spacing and chin height with the later costumes.
const EARLY_CROPS=[Vector3(337,278,225),Vector3(947,283,230),Vector3(350,884,244),Vector3(958,893,244)]
func early_faces():
 if early_atlas==null:
  var image=preload("res://scripts/hd_image.gd").art("res://art/battle/early_faces.png")
  image.generate_mipmaps()
  early_atlas=ImageTexture.create_from_image(image)
 return early_atlas
var g
var b
var tab="wheel"
var escape_choice=0
var angle=0.
var start_angle=0.
var turn_time=0.
var selected=0:
 set(value):
  if value!=selected:
   start_angle=angle
   turn_time=0.
   selected=value
var inspected=0
var previous=""
var target_origin=0
var effect_index=0
var center=Vector2(cfg.wheel[0],cfg.wheel[1])
var gold=Color(cfg.ready_color)
var violet=Color(cfg.cast_color)
var aqua=Color("8de4ef")
var base=Color("14152af5")
var steps=[]
var last_row=[]
var ready_pending=false
var duration=0.
var clock_time=0.
const CLOCKWISE=[0,2,3,4,1]
var labels=["attack","guard","spell","bag","escape"]

var warning_left=0.
func insufficient():
 if tab!="spell" or g.sel<1:return false
 var actor=b.state.team[b.state.who]
 if g.sel==actor.skills.size()+4:return actor.sp<b.db.spark.cost
 if g.sel>actor.skills.size():return false
 return actor.sp<b.cost(b.db.skills[str(int(actor.skills[g.sel-1]))],actor)

func low_sp():
 warning_left=1.5
 g.effect("buzzer_se")

func notice(h,text):
 decor.panel(h,491,20,236,62,true)
 label(h,text,609-bold_font(h).get_string_size(text,0,-1,21).x/2,59,206,21,gold)

func reset(game):
 warning_left=0.
 g=game
 b=g.combat
 b.pouch=false
 tab="wheel"
 selected=0
 angle=0.
 start_angle=0.
 turn_time=0.
 inspected=0
 previous=""
 steps.clear()
 last_row=[]
 ready_pending=false
 duration=0.
 clock_time=0.

func t(k):
 return g.texts.text("ring/"+k,k)

var gray_faces={}
func gray_face(texture):
 if not gray_faces.has(texture):
  var image=texture.get_image()
  image.clear_mipmaps()
  image.convert(Image.FORMAT_LA8)
  image.convert(Image.FORMAT_RGBA8)
  image.generate_mipmaps()
  gray_faces[texture]=ImageTexture.create_from_image(image)
 return gray_faces[texture]

const PARTY_CREST={6:"比那名居天子",7:"永江 衣玖",8:"宇佐见 莲子",9:"梅莉",10:"梅莉"}
const PARTY_FOCUS={6:Vector2(.5,.452),7:Vector2(.5,.46),8:Vector2(.5,.443),9:Vector2(.5,.455),10:Vector2(.5,.455)}
func face(h,a,pos,r,mini=false):
 var id=int(a.id)
 var chapter=PARTY_FOCUS.has(id) and not h.g.hd.is_empty()
 var early=int(a.id) in [1,2] and not h.g.hd.is_empty()
 if not chapter and not early and atlas==null:
  var im=preload("res://scripts/hd_image.gd").art(cfg.atlas)
  im.generate_mipmaps()
  atlas=ImageTexture.create_from_image(im)
 var col=int(cfg.columns.get(str(int(a.id)),0))
 var texture=early_faces() if early else atlas
 var guest={6:"htenshi.png",7:"hiku.png",8:"hlianzi.png",9:"hmeili.png",10:"hmeili.png"}.get(int(a.id),"")
 if chapter:texture=portrait_sheet("renko" if id==8 else "party")
 elif guest!="":texture=h.g.tex(guest)
 var src=cfg.mini[col] if mini else cfg.faces[col]
 var corners=PackedVector2Array()
 var uv=PackedVector2Array()
 for j in 48:
  var dir=Vector2.from_angle(j*TAU/48.)
  corners.append(pos+dir*r)
  dir*=.91
  if chapter and id==8:
   uv.append(PARTY_FOCUS[id]+dir*.48)
  elif chapter:
   var cell=mini(id,9)-6
   uv.append((Vector2(cell%2,cell/2)+PARTY_FOCUS[id]+dir*.49)*.5)
  elif guest!="":uv.append(Vector2(.5,.46)+dir*.49)
  elif early:
   var crop=EARLY_CROPS[col+2*int(mini)]
   uv.append((Vector2(crop.x,crop.y)+dir*crop.z)/texture.get_size())
  else:
   uv.append(Vector2((col+src[0]+dir.x*src[2]*.5)/3.,(int(mini)+src[1]+dir.y*src[2]*.5)/2.))
 h.draw_circle(pos,r+2,base)
 var combat=h.g.combat
 var slot=combat.state.team.find_custom(func(unit):return is_same(a,unit))
 var hp=combat.shown_hp(-1-slot) if slot>=0 and h.g.mode in ["battle","win","lost"] else a.hp
 var danger=hp>0 and hp*4<=a.maxhp
 if hp<=0:texture=gray_face(texture)
 h.draw_polygon(corners,PackedColorArray([Color.WHITE if hp>0 else Color("ababab")]),uv,texture)
 if danger:
  var pulse=.78+.22*sin(h.g.clock*4.)
  for i in 6:
   h.draw_arc(pos,r,0,TAU,64,Color(1.,.04,.07,.13*pulse),r*(.14+.07*i),true)
 h.draw_arc(pos,r,0,TAU,64,Color("ff6859") if danger else (gold if hp>0 else Color.GRAY),1.6,true)

const FOE_HEADS={2:[226,323],10:[656,328],11:[1090,320],22:[1525,301],20:[1957,317]}
const BEAST_HEADS=["小蜜蜂","蜂后","蝙蝠","毛玉","影牙巨龙","冰霜巨龙","坚甲兽","鲤鱼王","史莱姆","蘑菇","小幽灵","暗影之眼","拟态魔","魔剑"]
var portraits={}

func portrait_sheet(key):
 if not portraits.has(key):
  var im=preload("res://scripts/hd_image.gd").art("res://art/battle/"+key+"_portraits.png")
  if im==null or im.is_empty():return null
  im.generate_mipmaps()
  portraits[key]=ImageTexture.create_from_image(im)
 return portraits[key]

# The two students share a sprite filename but have different portraits.
const HEAD_CROPS=[Vector3(268,263,241),Vector3(642,646,590),Vector3(1280,258,250),Vector3(290,789,214),Vector3(794,789,220)]
func battle_head(a):
 match a.img:
  "b妖梦.png":return 0
  "b幽幽子.png":return 1
  "b黑衣人1.png":return 2
  "b剑道馆弟子1.png":return {10:3,11:4}.get(int(a.id),-1)
 return -1

func head_uv(index,v,tex):
 var region=HEAD_CROPS[index]
 return (Vector2(region.x,region.y)+v*region.z)/tex.get_size()

const ENEMY_RADIUS=.95
const ONI_HEADS={"b萃香.png":Vector2(420,423),"b小萃香.png":Vector2(420,423),"b勇仪.png":Vector2(1297,423)}
# Pre-filter the two faces for the small HUD circles, which use nearest sampling.
func oni_sheet(radius):
 var side=112 if radius<=48 else 224
 var key="oni_"+str(side)
 if not portraits.has(key):
  var im=preload("res://scripts/hd_image.gd").art("res://art/battle/oni_portraits.png")
  im.fix_alpha_edges()
  im.resize(side*2,side,Image.INTERPOLATE_LANCZOS)
  im.generate_mipmaps()
  portraits[key]=ImageTexture.create_from_image(im)
 return portraits[key]
const VISITOR_FACE=["",390,315,251]
func enemy_face(h,a,p,r,mini):
 var crops=cfg.enemy_faces.get(a.img)
 var crop
 var tex
 var id=int(a.get("id",0))
 var head=battle_head(a) if not g.hd.is_empty() else -1
 var oni=not g.hd.is_empty() and a.img in ONI_HEADS
 if a.img=="bS娘.png" and not g.hd.is_empty():
  tex=g.visitors.get_art("hVisitorS.png")
  crop=VISITOR_FACE
 elif a.img=="b小蛇.png" and not g.hd.is_empty():
  tex=g.field_art.picture("viper")
  crop=["",768,201,117]
 elif a.img=="b蝎子.png" and not g.hd.is_empty():
  tex=g.artwork(a.img)
  crop=["",tex.get_width()*.54,tex.get_height()*.59,tex.get_width()*.50]
 elif oni:
  tex=oni_sheet(r*h.get_global_transform_with_canvas().x.length())
  var scale=tex.get_height()/887.
  var focus=ONI_HEADS[a.img]*scale
  crop=["",focus.x,focus.y,414*scale]
 elif not g.hd.is_empty() and b.poses.CH2.has(a.img):
  tex=g.artwork(a.img)
  var focus={"b鬼神大.png":Vector3(.64,.255,.216),
   "b魔兽哥斯拉.png":Vector3(.75,.3,.225),"b遗迹恶魔.png":Vector3(.77,.32,.216)}.get(a.img,Vector3(.61,.247,.26))
  var radius=minf(tex.get_width()*.48,tex.get_height()*focus.z)
  crop=["",tex.get_width()*focus.x,tex.get_height()*focus.y,radius]
 elif head>=0:
  tex=portrait_sheet("yuyuko" if head==1 else "dojo")
 elif id in [2,27] and not g.hd.is_empty():
  tex=portrait_sheet("foe")
  crop=["",226,323,249]
 elif crops==null and not g.hd.is_empty():
  if FOE_HEADS.has(id):
   tex=portrait_sheet("foe")
   crop=["",FOE_HEADS[id][0],FOE_HEADS[id][1],209]
  else:
   var index={8:14,15:15}.get(id,BEAST_HEADS.find(a.img.trim_prefix("b").trim_suffix(".png")))
   if index>=0:
    tex=portrait_sheet("beast")
    if tex:
     var cell=tex.get_width()/4.
     crop=["",(index%4+.5)*cell,(floori(index/4.)+.5)*cell,cell*.496]
 if tex==null:
  if crops!=null:
   crop=crops[int(mini)]
  elif not g.hd.is_empty() and b.poses.atlas.enemies.has(a.img):
   var sz=g.artwork(a.img).get_size()
   crop=[a.img,sz.x*.53,sz.y*.46,minf(sz.x,sz.y)*.48]
  elif not mini and cfg.monster_crops.has(a.img):
   crop=[a.img]+cfg.monster_crops[a.img]
  else:
   tex=g.artwork(a.img)
   if tex==null:return false
   var span=tex.get_size()
   crop=[a.img,span.x*.5,span.y*.45,minf(span.x,span.y)*.45]
  tex=g.artwork(crop[0]) if crops==null else g.tex(crop[0])
 var points=PackedVector2Array()
 var uv=PackedVector2Array()
 for j in 48:
  var v=Vector2.from_angle(j*TAU/48.)
  points.append(p+v*r)
  v*=ENEMY_RADIUS
  uv.append(head_uv(head,v,tex) if head>=0 else (Vector2(crop[1],crop[2])+v*crop[3])/tex.get_size())
 h.draw_circle(p,r+2 if mini else r,base if crops!=null or oni else Color("726686"))
 h.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,tex)
 h.draw_arc(p,r,0,TAU,48,Color("ffb6b9") if mini else gold,1.6,true)
 return true

var marks=preload("res://scripts/effect_marks.gd").new()
var heavy
func bold_font(h):
 if heavy==null:
  heavy=FontVariation.new()
  heavy.base_font=h.font
  heavy.variation_embolden=.65
 return heavy

func label(h,text,x,y,width,size,color):
 bold_font(h)
 while size>12 and heavy.get_string_size(text,0,-1,size).x>width:size-=1
 h.draw_string(heavy,Vector2(x,y),text,0,width,size,color)

func displayed_marks(i):
 var keys=marks.visible_keys(b.shown_unit(-1-i),b.db)
 if b.shown_hp(-1-i)>0:keys.erase("1")
 return keys

func badge(h,i):
 var scale=1.07
 h.draw_set_transform(Vector2(1280*(1.-scale),0),0,Vector2.ONE*scale)
 var s=b.state
 var a=s.team[i]
 var active=not busy() and i==s.who and g.mode=="battle" and g.events.scene==""
 var x=1006 if active else 1016
 var y=16+i*78
 for j in i:
  if not displayed_marks(j).is_empty():y+=25
 var hp=b.shown_hp(-1-i)
 var shown=b.shown_unit(-1-i)
 var kind=int(cfg.columns.get(str(int(a.id)),0))
 var silk=cfg.silks[kind]
 var keys=displayed_marks(i)
 decor.sash(h,x,y,68 if keys.is_empty() else 93,silk,active)
 var p=Vector2(x+34,y+34)
 face(h,a,p,30)
 var left=x+73
 var edge=1244
 var color=Color("fff1bf") if active else Color("fff6e2")
 label(h,g.texts.unit(a),left,y+17,111,16,color)
 var pose=b.stance(a,hp,i)
 var tag=t("ko") if hp<=0 else (t("cast") if pose==1 else (t("guard") if pose==2 else (t("active") if active else "")))
 h.draw_string(bold_font(h),Vector2(edge-51,y+17),tag,2,51,13,Color("ffda82"))
 for j in 2:
  var value=hp if j==0 else shown.sp
  var cap=shown.maxhp if j==0 else shown.maxsp
  var warning=j==0 and value*4<=cap
  var tint=Color("ffad95") if j==0 else Color("8fe3ff")
  var baseline=y+35+j*21
  label(h,t("health" if j==0 else "spirit"),left,baseline,32,13,tint)
  var suffix=" / %d"%cap
  var width=heavy.get_string_size(suffix,0,-1,12).x
  h.draw_string(heavy,Vector2(edge-width,baseline),suffix,0,-1,12,Color("c2cde1"))
  h.draw_string(heavy,Vector2(left+34,baseline),str(int(value)),2,edge-width-left-34,15,Color("ff7767") if warning else Color.WHITE)
  var fill=Color("ff4a3f") if warning else (Color("ff796c") if j==0 else Color("5bceef"))
  decor.vital_bar(h,Vector2(left,baseline+5),edge-left,value,cap,fill)
 marks.row(h,keys,Vector2(left+9,y+79),7,shown,b.db,bold_font(h))

 h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func fraction(a):
 if a.has("casting"):return clampf(float(a.rt)/maxf(1,a.rtp),0.,1.)
 return clampf(float(a.at)/maxf(1,b.state.maxat),0.,1.)

func phoenix_cast(a):
 if not a.actor or int(a.id) not in [1,3] or not a.has("casting") or a.casting.has("pair"):return false
 var index=int(a.casting.get("command",0))-1
 return index>=0 and index<a.skills.size() and int(a.skills[index])==1

func snapshot():
 var row=[]
 for a in b.state.team+b.state.foes:
  row.append([fraction(a),a.has("casting"),a.hp>0,a.guard,int(a.get("combo_ticks",0)) if a.hp>0 else 0,phoenix_cast(a),int(a.get("casting",{}).get("skill_id",0))])
 return row

func push(row):
 last_row=row

func arrival_tick():
 var seconds=-duration
 for step in steps:seconds+=step[2]
 return ceili(40.*maxf(0.,seconds))

func record(before,ticks):
 var hold=(b.next_tick()-int(b.elapsed*40)-arrival_tick())/40.
 if hold>0.:
  var pose=before if last_row.is_empty() else last_row
  steps.append([pose,pose,hold,false])
 last_row=snapshot()
 if ticks>0:steps.append([before,last_row,ticks/float(cfg.at_fps),true])

func busy():
 return not steps.is_empty() or b.next_tick()>int(b.elapsed*40)

func progress(i):
 if steps.is_empty():return fraction(b.state.foes[i-b.state.team.size()])
 var step=steps[0]
 return lerpf(step[0][i][0],step[1][i][0],duration/step[2])

func tick(dt,step_time=-1.):
 warning_left=maxf(0.,warning_left-dt/Engine.time_scale)
 turn_time=minf(cfg.turn_seconds,turn_time+dt/Engine.time_scale)
 angle=lerp_angle(start_angle,-CLOCKWISE.find(selected)*TAU/5.,smoothstep(0.,cfg.turn_seconds,turn_time))
 if tab=="status" or g.events.scene!="":return
 if step_time>=0.:dt=step_time
 while not steps.is_empty() and dt>0.:
  var step=steps[0]
  var used=minf(dt,step[2]-duration)
  if step[3]:clock_time+=used
  dt-=used
  duration+=used
  if duration<step[2]:break
  steps.pop_front()
  duration=0.
 if ready_pending and not busy() and g.mode=="battle" and g.events.scene=="":
  ready_pending=false
  g.effect("at_ready")

func combo_remaining():
 var s=b.state
 var e=b.shown_unit(int(s.target))
 if b.shown_hp(int(s.target))<=0:return 0
 if steps.is_empty():return int(e.get("combo_ticks",0))
 var step=steps[0]
 var i=s.team.size()+int(s.target)
 var start=step[0][i][4]
 var end=step[1][i][4]
 if end>=start:return start
 return maxi(end,start-floori(duration*cfg.at_fps))

func display_row(source):
 # Never mutate queued AT snapshots. A lethal hit and a revival both change
 # token visibility on their contact frame, even when the AT bar is stationary.
 var row=[]
 for i in source.size():
  var slot=-1-i if i<b.state.team.size() else i-b.state.team.size()
  var token_state=source[i].duplicate()
  token_state[2]=b.shown_hp(slot)>0
  row.append(token_state)
 return row

func rail(h):
 var s=b.state
 var left=304.
 var span=661.
 var y0=662
 decor.rail_back(h,Vector2(left,y0),span)
 h.draw_set_transform(Vector2(0,cfg.fan_offset),0,Vector2.ONE)
 decor.fan(h)
 var turn=b.displayed_turn()
 label(h,g.texts.ui("round_label",{"number":int(turn[1])}),101,589,96,18,Color("892c25"))
 label(h,g.texts.ui("moves_left",{"count":int(turn[2])}),65,612,150,14,Color("312021"))
 var e=s.foes[s.target]
 label(h,g.texts.ui("combo_left",{"ticks":int(combo_remaining())}),78,634,125,14,Color("55302b"))
 h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
 for i in 13:
  var p=Vector2(left+span*i/12.,y0)
  var phase=(1.+cos(i*TAU/12.))*.5
  var r=18.
  if i<12:
   var end=p+Vector2(span/12.,0)
   h.draw_line(p,end,Color(gold,.68),1.4,true)
   h.skin.star(p.x+span/24.,p.y,3,gold)
  h.draw_circle(p,r+2,Color("1d1022"))
  if i==12:
   decor.rail_seal(h,p)
  elif i!=6:
   var points=PackedVector2Array()
   for j in 33:
    var a=j*PI/32.
    points.append(p+Vector2(-sin(a),cos(a))*r)
   for j in range(31,0,-1):
    var a=j*PI/32.
    points.append(p+Vector2((phase*2-1)*sin(a),cos(a))*r)
   var gradient=PackedColorArray()
   for v in points:gradient.append(Color("a9824a").lerp(Color("fff2bd"),clampf((v.y-p.y+r)/(r*2),0,1)))
   h.draw_polygon(points,gradient)
  h.draw_arc(p,r,0,TAU,48,gold,1.5,true)
  h.skin.star(p.x,p.y-20,3,gold)
 var members=s.team+s.foes
 var row=display_row(snapshot() if steps.is_empty() else steps[0][1])
 var positions=layout(row,left,span)
 var from_positions=positions if steps.is_empty() else layout(display_row(steps[0][0]),left,span)
 var f=1. if steps.is_empty() else duration/steps[0][2]
 for i in positions:
  var pos=from_positions.get(i,positions[i]).lerp(positions[i],f)
  token(h,members[i],pos,row[i][1],g.mode=="battle" and not busy() and i==s.who)

const TOKEN_RADIUS=21.
const TOKEN_SPACE=TOKEN_RADIUS+2.

func layout(row,left,span):
 var result={}
 # Keep AT order even when several tokens share a phase.
 for casting in [false,true]:
  var ids=range(row.size()).filter(func(i):return row[i][2] and bool(row[i][1])==casting)
  ids.sort_custom(func(i,j):return row[i][0]>row[j][0])
  var tracks=[]
  var edge=left+span+TOKEN_SPACE
  for i in ids:
   var x=minf(edge-TOKEN_SPACE,left+span*row[i][0])
   tracks.append(x)
   edge=x-TOKEN_SPACE
  edge=left-TOKEN_SPACE
  for j in range(ids.size()-1,-1,-1):
   var i=ids[j]
   var x=maxf(edge+TOKEN_SPACE,tracks[j])
   edge=x+TOKEN_SPACE
   result[i]=Vector2(x,610 if casting else 662)
 return result

func token(h,a,pos,casting,active):
  var radius=TOKEN_RADIUS
  if a.actor:
   if active and not casting:h.skin.glow(pos.x,pos.y,28,gold)
   face(h,a,pos,radius)
  elif not enemy_face(h,a,pos,radius,true):
   h.draw_circle(pos,TOKEN_SPACE,base)
   h.draw_circle(pos,radius,Color("7e294c"))
   h.draw_arc(pos,radius,0,TAU,48,Color("ffb6b9"),1.6,true)
   h.art(a.img,pos.x-radius,pos.y-radius,2*radius,2*radius)
  if casting:
   h.draw_arc(pos,radius+2,0,TAU,36,violet,2,true)

func node(i):
 return center+Vector2.from_angle(angle-PI/2+CLOCKWISE.find(i)*TAU/5)*cfg.radius

func crest(h,a):
 var r=cfg.radius*0.45
 var col=int(cfg.columns.get(str(int(a.id)),-1))
 if col<0 and not PARTY_CREST.has(int(a.id)):
  face(h,a,center,r)
  return
 var tex=g.tex("kamon_"+PARTY_CREST[int(a.id)]+".png" if col<0 else cfg.kamon[col])
 h.draw_texture_rect_region(tex,Rect2(center-Vector2.ONE*r,Vector2.ONE*r*2),Rect2(0,1,128,130))

func wheel(h):
 var s=b.state
 var a=s.team[s.who]
 decor.dial(h,center,cfg.radius,angle,selected,CLOCKWISE,not g.events.can_escape(),labels.map(func(k):return t(k)),func():crest(h,a),cfg.silks[int(cfg.columns.get(str(int(a.id)),0))],heavy)

func spell_ids():
 var a=b.state.team[b.state.who]
 var ids=range(1,a.skills.size()+1)
 if b.knows_spark(a):ids.append(a.skills.size()+4)
 return ids

func menu_area(items,detailed):
 return Rect2(22 if detailed else 481,248,308 if items else 425,258)

func menu(h):
 var items=tab=="bag"
 var rows=b.remedies() if items else spell_ids()
 var idx=b.cursor if items else rows.find(g.sel)
 var first=int(maxi(0,idx)/6)*6
 var actor=b.state.team[b.state.who]
 var detailed=not items and g.platform.skill_details==1 and g.sel>0
 var area=menu_area(items,detailed)
 var x=area.position.x-11
 var w=area.size.x+22
 decor.panel(h,x,202,w,317,true)

 label(h,t(tab),x+22,236,65,21,gold)
 h.txt(x+w-87,234,"%d / %d"%[idx+1,rows.size()],15,h.DIM)
 if rows.is_empty():
  h.txt(x+22,287,t("vacant" if items else "empty"),17)
  return
 for j in range(first,mini(rows.size(),first+6)):
  var entry=rows[j]
  var name=""
  var tail=""
  var icon=""
  var low_spirit=false
  if items:
   name=g.texts.product(entry[0])
   tail="× %d"%entry[1]
   icon=entry[0].icon
  else:
   var number=34 # 小火苗在战斗列表中使用独立指令编号。
   var amount=b.db.spark.cost
   name=g.texts.text("log/spark")
   if entry<=actor.skills.size():
    number=int(actor.skills[entry-1])
    var skill=b.db.skills[str(number)]
    name=g.texts.skill(number,skill.name)
    amount=b.cost(skill,actor)
   icon=g.kit.rules.skill_icons[str(number)]
   low_spirit=actor.sp<amount
   tail=t("cost")%int(amount)
  h.moon.row(x+11,248+(j-first)*43,w-22,name,j==idx,tail,icon,39,heavy,not items,low_spirit)
 var desc=""
 if items:desc=g.texts.product(rows[idx][0],"description")
 elif g.sel>0 and g.sel<=actor.skills.size():
  var id=int(actor.skills[g.sel-1])
  desc=g.texts.text("skill/%d/description"%id,b.db.skills[str(id)].description)
 elif g.sel==actor.skills.size()+4:
  desc=g.texts.text("skill/34/description")
 if detailed:h.draw_set_transform(Vector2(28,0))
 if detailed and g.sel>actor.skills.size():
  decor.panel(h,439,182,520,230,true)
  h.moon.body(desc,462,223,472,17,3)
  var data=[["灵力消耗",str(int(b.db.spark.cost))],["持有数量","%d / %d"%[b.state.loot.get(b.db.spark.name,0),99+b.state.variables.get("11",0)]],["本次制作","%s × %d"%[b.db.spark.name,b.spark_quantity()]]]
  for i in data.size():
   label(h,data[i][0],463,296+36*i,158,17,gold)
   label(h,data[i][1],623,296+36*i,315,17,h.PAPER)
 elif detailed:details(h,actor,b.db.skills[str(int(actor.skills[g.sel-1]))],desc)
 elif desc!="":
  decor.panel(h,24,399,435,120,true)
  h.moon.body(desc,45,428,393,16,4)
 if detailed:h.draw_set_transform(Vector2.ZERO)

func status_units():
 return b.state.team+b.state.foes.filter(func(unit):return unit.hp>0)

func status(h):
 var units=status_units()
 inspected=posmod(inspected,units.size())
 var a=units[inspected]
 h.box(0,0,1280,720,Color("08071dae"))
 effect_index=g.kit.profile(h,a,inspected,units.size(),effect_index)

func target_tip(index):
 var foot=b.point(index)
 var height=b.foe_height(b.state.foes[index])
 return foot-Vector2(0,minf(foot.y-132.,height*.89+9+sin(b.elapsed*7)*3))

func escape_button(i):
 return Rect2(463+186*i,372,168,46)

func escape_dialog(h):
 h.box(0,0,1280,720,Color("080e1c99"))
 decor.panel(h,428,278,424,164,true)
 h.skin.moon(489,322,15)
 h.draw_string(h.serif,Vector2(512,331),t("confirm")+"？",HORIZONTAL_ALIGNMENT_CENTER,256,25,gold)
 h.rule(463,350,354)
 for i in 2:
  var rect=escape_button(i)
  var active=escape_choice==i
  if active:
   h.skin.ribbon(rect.position.x,rect.position.y,rect.size.x,rect.size.y,h.skin.red,true)
  else:
   h.skin.frame(rect.position.x,rect.position.y,rect.size.x,rect.size.y,h.skin.jade,8)
  var caption=t("escape") if i==0 else g.texts.ui("pause_cancel")
  h.draw_string(h.font,rect.position+Vector2(0,30),caption,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,19,h.PAPER)

func draw(h):
 var s=b.state
 rail(h)
 if b.escaping:notice(h,"正在逃跑…")
 elif warning_left>0.:notice(h,g.texts.text("log/low_sp"))
 if busy():
  decor.clock_face(h,center,cfg.radius,clock_time)
  return
 if tab=="recipient":
  var group=g.kit.party_item(true)
  for i in s.team.size():
   if not group and i!=b.recipient:continue
   var rect=b.party_rect(i)
   var p=Vector2(rect.get_center().x,rect.position.y-7.+sin(b.elapsed*7.)*3.)
   h.draw_colored_polygon(PackedVector2Array([p,p+Vector2(-12,-17),p+Vector2(12,-17)]),gold)
   h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(-8,-15),p+Vector2(8,-15)]),Color("19887f"))
   h.art(b.remedies()[b.cursor][0].icon,p.x-14,p.y-49,28,28)
  return
 if tab=="enemy":
  var tip=target_tip(s.target)
  h.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-12,-17),tip+Vector2(12,-17)]),gold)
  h.draw_colored_polygon(PackedVector2Array([tip+Vector2(0,-4),tip+Vector2(-8,-15),tip+Vector2(8,-15)]),Color("bd283e"))
  return
 wheel(h)
 if tab=="escape":
  escape_dialog(h)
  return
 if s.troop in [1,2] and tab=="wheel" and g.events.scene=="" and not g.speed_label.visible:
  var hint=g.texts.ui("teach_status" if s.troop==1 else "teach_speed")
  var width=ceilf(h.font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)+52.
  var left=640.-width*.5
  h.moon.plate(left,84,width,40)
  h.draw_string(h.font,Vector2(left,111),hint,HORIZONTAL_ALIGNMENT_CENTER,width,19,h.GOLD)
 if tab in ["bag","spell"]:
  menu(h)
  if tab=="bag":h.moon.fit(g.texts.unit(s.team[b.recipient] if b.pouch else s.foes[s.target]),555,236,150,16)
  for key in ["spark_blocked","spark_full","empty","silence","target_invalid"]:
   if g.logtext==g.texts.text("log/"+key):
    h.moon.fit(g.logtext,490,548,315,17,gold)
    break
 if selected==4 and not g.events.can_escape():
  h.moon.fit(t("locked"),center.x-233,center.y-39,144,18,gold)
 if tab=="status":status(h)
func back():
 warning_left=0.
 if b.pouch:b.pouch=false
 tab="wheel"
 g.sel=0

func choose(i):
 var s=b.state
 var a=s.team[s.who]
 back()
 selected=i
 match i:
  0:begin_target()
  1:
   g.sel=a.skills.size()+1
   g.key(KEY_ENTER)
   selected=0
  2:
   tab="spell"
   var ids=spell_ids()
   if ids:g.sel=ids[0]
  3:
   g.key(KEY_I)
   tab="bag"
  4:
   if g.events.can_escape():
    escape_choice=0
    tab="escape"
   else:g.effect("buzzer_se")

func begin_target():
 target_origin=b.state.target
 if b.state.foes[target_origin].hp<=0:b.target(1)
 tab="enemy"

func commit_action():
 var who=b.state.who
 var turn=g.turn
 var skill=g.sel>0
 g.key(KEY_ENTER)
 if not skill or g.mode!="battle" or turn!=g.turn or who!=b.state.who or g.sel==0 or busy():
  back()
  selected=0
 else:tab="spell"

func input(k):
 if k in [KEY_F5,KEY_F9,KEY_F11,KEY_F6,KEY_F8,KEY_EQUAL,KEY_PLUS,KEY_MINUS,KEY_KP_ADD,KEY_KP_SUBTRACT]:return false
 if busy():return true
 var ok=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z,KEY_E]
 var delta=int(k in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D])-int(k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A])
 if tab=="escape":
  if delta:
   escape_choice=1-escape_choice
   g.effect("cursor_se")
  elif k==KEY_ESCAPE or (ok and escape_choice==1):
   back()
   g.effect("cancel_se")
  elif ok:
   back()
   b.begin_escape()
  return true
 if tab=="recipient":
  if k==KEY_ESCAPE:
   tab="bag"
  elif delta or k in [KEY_Q,KEY_R]:
   if not g.kit.party_item(true):
    b.recipient=posmod(b.recipient+(delta if delta else (1 if k==KEY_R else -1)),b.state.team.size())
    g.effect("cursor_se")
  elif ok:
   g.key(KEY_ENTER)
   if not b.pouch:
    back()
    selected=0
   else:g.effect("buzzer_se")
  return true
 if tab=="status":
  if k in [KEY_V,KEY_ESCAPE]:tab=previous
  elif k==KEY_TAB:
   inspected=posmod(inspected+1,status_units().size())
   effect_index=0
  elif delta:
   effect_index=g.kit.move_effect(status_units()[inspected],effect_index,k,delta)
  return true
 if k==KEY_V:
  previous=tab
  tab="status"
  inspected=int(b.state.who)
  effect_index=0
  return true
 if tab=="enemy":
  if k==KEY_ESCAPE:
   b.state.target=target_origin
   tab="spell" if g.sel>0 else "wheel"
  elif delta or k in [KEY_Q,KEY_R]:
   b.target(delta if delta else (1 if k==KEY_R else -1))
   g.effect("cursor_se")
  elif ok:commit_action()
  return true
 if k==KEY_ESCAPE:
  back()
  return true
 if k in [KEY_Q,KEY_R]:
  g.key(k)
  return true
 if k==KEY_I:
  if tab=="bag":back()
  else:choose(3)
  return true
 if delta:g.effect("cursor_se")
 if tab=="wheel":
  if delta:selected=CLOCKWISE[posmod(CLOCKWISE.find(selected)+delta,5)]
  if ok:choose(selected)
 else:
  var items=tab=="bag"
  var rows=b.remedies() if items else spell_ids()
  if rows.is_empty():return true
  if delta:
   if items:b.cursor=posmod(b.cursor+delta,rows.size())
   else:g.sel=rows[posmod(rows.find(g.sel)+delta,rows.size())]
  if ok:
   if items:
    tab="recipient"
    var revive=int(b.db.remedies[str(int(rows[b.cursor][0].id))].scope)==5
    if (b.state.team[b.recipient].hp<=0)!=revive:
     var first=b.state.team.find_custom(func(a):return (a.hp<=0)==revive)
     if first>=0:b.recipient=first
    g.logtext=""
    return true
   if b.selected_scope()==1:
    var a=b.state.team[b.state.who]
    var sk=b.db.skills[str(int(a.skills[g.sel-1]))]
    if a.sp>=b.cost(sk,a) and b.blocked(a,sk)=="" and not (b.ai.restriction(a)==1 and sk.atk_f==0):
     begin_target()
     return true
   commit_action()
 return true

func click(pos):
 if busy():return
 if tab=="escape":
  for i in 2:
   if escape_button(i).has_point(pos):
    escape_choice=i
    input(KEY_ENTER)
    break
  return
 if tab=="recipient":
  for i in b.state.team.size():
   var rect=b.party_rect(i)
   var pad=Vector2(maxf(32,rect.size.x*.55),rect.size.y*.55)
   if Rect2(rect.get_center()-pad,pad*2).has_point(pos):
    b.recipient=i
    input(KEY_ENTER)
    return
  return
 if tab=="enemy":
  var pick=-1
  var nearest=INF
  for i in b.state.foes.size():
   var foe=b.state.foes[i]
   if foe.hp<=0:continue
   var size=b.foe_height(foe)
   var center_at=b.point(i)-Vector2(0,size*.405)
   var distance=pos.distance_to(center_at)
   if distance<nearest and distance<=maxf(26.,size*.55):
    pick=i
    nearest=distance
  if pick>=0:
   b.state.target=pick
   commit_action()
  return
 if tab=="status":return
 var detailed=tab=="spell" and g.platform.skill_details and g.sel>0
 var list_area=menu_area(tab=="bag",detailed)
 if tab in ["spell","bag"] and list_area.has_point(pos):
  var items=tab=="bag"
  var rows=b.remedies() if items else spell_ids()
  var idx=b.cursor if items else rows.find(g.sel)
  var n=int(maxi(0,idx)/6)*6+int((pos.y-248)/43)
  if n<rows.size():
   if n==idx:input(KEY_ENTER)
   elif items:b.cursor=n
   else:g.sel=rows[n]
  return
 for i in 5:
  if pos.distance_to(node(i))<=cfg.radius*(48 if selected==i else 40)/108.:
   choose(i)
   return

const Stats=preload("res://scripts/formula.gd")
func detail_rows(actor,sk,party=null):
 var power=sk.power+Stats.upgrade(sk,actor.actor,actor.level,b.state.variables.get("25",0),1)
 var rows=[[t("scope"),t("scope%d"%sk.scope)],[t("power"),t("multi")%[power,sk.hits.size()] if sk.hits.size()>1 else str(int(power))]]
 var sum=0.
 for pair in sk.hits:sum+=pair[1]
 var ratio=sum/(10.*maxi(1,sk.hits.size()))
 if power!=0 and not is_equal_approx(ratio,1.):rows.append([t("boost"),t("ratio")%ratio])
 var total=Stats.skill_accuracy(actor,sk,Stats.accuracy_value(actor,b.db.states))
 var hit="%d / %d"%[sk.hit,roundi(total)]
 if Stats.has_id(sk.element_set,b.db.ignore_evade):hit=t("sure")
 elif actor.effects.has("28"):hit=t("absolute")
 var cast=b.ai.cast_cost(actor,sk,b.state.team if party==null else party)
 rows.append_array([[t("factor"),t("attack_f")%[sk.atk_f,sk.int_f]],["",t("ability_f")%[sk.str_f,sk.dex_f,sk.agi_f]],[t("defenses"),t("protect_f")%[sk.pdef_f,sk.mdef_f,sk.eva_f]],[t("variance"),str(int(sk.variance))],[t("hit"),hit],[t("casting"),str(int(cast)) if cast>0 else t("instant")]])
 var elements=[]
 var races=[]
 for n in sk.element_set:
  if n>0 and n<=16:
   var group=elements if n<=8 else races
   group.append(g.texts.text("beast/element/%d"%n))
 if elements:rows.append([t("element"),"、".join(elements)])
 if races:rows.append([t("race"),"、".join(races)])
 for pair in [["plus",sk.plus_state_set],["minus",sk.minus_state_set]]:
  var names=[]
  for n in pair[1]:names.append(b.db.states[str(int(n))].name)
  if names:rows.append([t(pair[0]),"、".join(names)])
 if sk.has("medium"):rows.append([t("requires"),g.texts.item(sk.medium[0])+" ×%d"%sk.medium[1]])
 return rows

func details(h,actor,sk,desc):
 decor.panel(h,439,105,520,469,true)
 h.moon.body(desc,462,136,472,16,3)
 var rows=detail_rows(actor,sk)
 var step=mini(28,int(307./rows.size()))
 for i in rows.size():
  var y=197+i*step
  label(h,rows[i][0],463,y,158,16,gold)
  h.moon.fit(rows[i][1],623,y,315,16)
 draw_history(h,actor,sk,463,507)

func draw_history(h,actor,sk,x,y):
 var history=b.state.get("spell_history",{}).get("%d/%d"%[actor.id,sk.id],{"count":0,"recent":[]})
 var averages=[]
 for j in 4:
  var value=0
  for entry in history.recent:value+=int(entry[j]/history.recent.size())
  averages.append(str(value))
 h.rule(x,y,470)
 label(h,t("history"),x,y+24,466,16,gold)
 h.txt(x,y+47," / ".join(averages) if history.count else t("none_yet"),16)
 h.moon.fit(t("used")%history.count,x+304,y+47,165,15,h.DIM)

func results(h,sheet,age):
 h.draw_set_transform(Vector2(-126,0))
 var ink=Color("193145")
 var red=Color("a82937")
 var rim=Color("50869e")
 var rect=Rect2(212,151,704,392)
 h.draw_rect(rect.grow(5),Color("13374855"))
 h.draw_rect(rect.grow(2),rim,false,3.)
 var corners=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
 var top=Color("e4f7facc")
 var bottom=Color("ccebf4cf")
 h.draw_polygon(corners,PackedColorArray([top,top,bottom,bottom]))
 h.draw_rect(rect.grow(-4),Color("ffffffba"),false,1.5)
 for p in corners:h.skin.star(p.x,p.y,6,h.PAPER)
 h.draw_line(Vector2(602,175),Vector2(602,505),Color(rim,.45),1.5)
 label(h,g.texts.text("log/win"),251,202,302,26,ink)
 h.draw_line(Vector2(243,221),Vector2(882,221),Color(rim,.52),1.5)
 for i in 2:
  var x=625+134*i
  h.draw_string(bold_font(h),Vector2(x,201),str(int(sheet.xp if i==0 else sheet.gold)),HORIZONTAL_ALIGNMENT_RIGHT,71,19,ink)
  label(h,g.texts.ui("result_gold" if i else "result_xp"),x+77,201,58,17,red)
 for i in sheet.rows.size():
  var row=sheet.rows[i]
  var y=244+i*84
  var tex=g.party[i].get_child(1).texture
  var actor=b.state.team[i]
  var region=b.trial_region(actor)
  if region.has_area() and int(actor.id) in [3,4,5]:
   var frame=b.drawings.frame(int(actor.id),0,69.)
   tex=frame[0]
   region=frame[4]
  elif region.has_area():tex=b.costume_sheet(actor)
  else:region=Rect2(Vector2.ZERO,tex.get_size()/4.)
  var size=region.size*(69./region.size.y)
  h.draw_texture_rect_region(tex,Rect2(Vector2(267-size.x*.5,y-4),size),region)
  var id=int(b.state.team[i].id)
  var curve=b.curve(id)
  var level=int(row[3])
  var xp=b.xp_for(id)
  var up=level>int(row[1])
  var ratio=1. if level==99 else clampf(float(xp-curve[level])/maxf(1.,curve[level+1]-curve[level]),0.,1.)
  label(h,row[0],302,y+20,164,20,ink)
  var lv="Lv.%d"%level
  if up:lv="Lv.%d → %d"%[int(row[1]),level]
  h.draw_string(bold_font(h),Vector2(450,y+20),lv,HORIZONTAL_ALIGNMENT_RIGHT,124,16,red if up else ink)
  h.box(302,y+37,189,11,Color("638590"))
  h.box(303,y+38,187,9,Color("e0f6ef"))
  h.box(303,y+38,187*ratio,9,Color("3eb683"))
  h.box(303,y+38,187*ratio,3,Color("8cf6aa"))
  label(h,"+%d"%int(row[2]),501,y+49,94,18,red)
 var j=0
 for name in sheet.drops:
  var y=235+j*42
  var icon=g.kit.product(name).icon
  if icon!="":h.art(icon,624,y,34,34)
  label(h,g.texts.item(name),668,y+24,161,18,ink)
  label(h,"×%d"%int(sheet.drops[name]),841,y+24,64,16,red)
  j+=1
 if sheet.bonus!="":label(h,sheet.bonus,248,521,631,17,red)

 h.draw_set_transform(Vector2.ZERO)
 for i in sheet.rows.size():
  if sheet.rows[i][3]>sheet.rows[i][1]:level_popup(h,i,age)

func level_popup(h,i,age):
 var t=age-.12*i
 if t<0. or t>=1.75:return
 var alpha=1.-smoothstep(1.18,1.75,t)
 var actor=b.party_rect(i)
 var y=actor.get_center().y+35.
 if t<.55:y-=38.*4.*(t/.55)*(1.-t/.55)
 elif t<.85:y-=9.*sin(PI*(t-.55)/.3)
 var text=g.texts.ui("result_up")
 var pos=Vector2(minf(1110.,actor.end.x+10.),y)
 h.draw_string_outline(bold_font(h),pos,text,0,-1,23,6,Color("6c2524",alpha))
 h.draw_string(bold_font(h),pos,text,0,-1,23,Color("ffe594",alpha))
 h.skin.star(pos.x-8,pos.y-8,5,Color("ffda71",alpha))

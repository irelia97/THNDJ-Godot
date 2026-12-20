extends Node2D
var g
var portraits=preload("res://scripts/gallery.gd").new()
var moon=preload("res://scripts/moon_menu.gd").new()
var skin=preload("res://scripts/skin.gd").new()
var font=SystemFont.new()
var serif=SystemFont.new()
const GOLD=Color("f2cd85")
const PAPER=Color("fff6dc")
const DIM=Color("b8cfd9")
const INK=Color("0c1925ef")
const RED=Color("b64135")
func _ready():
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei","SimHei"]
 serif.font_names=["STKaiti","KaiTi","SimSun"]
func txt(x,y,s,z=20,c=PAPER,f=font):
 draw_string(f,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
func box(x,y,w,h,c=INK):
 draw_rect(Rect2(x,y,w,h),c)
func rule(x,y,w):
 box(x,y,w,1,Color(GOLD,.58))
var gray_icons={}
func art(n,x,y,w,h,alpha=1.,gray=false):
 if not n:return
 var t=g.artwork(n)
 if gray:
  if not gray_icons.has(t):
   var image=t.get_image()
   image.convert(Image.FORMAT_LA8)
   image.convert(Image.FORMAT_RGBA8)
   var icon=ImageTexture.create_from_image(image)
   icon.set_size_override(t.get_size())
   gray_icons[t]=icon
  t=gray_icons[t]
 var size=t.get_size()
 var q=size*min(w/size.x,h/size.y)
 draw_texture_rect(t,Rect2(Vector2(x+(w-q.x)/2,y+h-q.y),q),false,Color(1,1,1,alpha))
func jewel(x,y,r,c):
 draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)]),c)
func speech(x,y,w):
 g.dialogue.sync(g)
 var d=g.dialogue
 var z=24 if d.body.length()<94 else (19 if d.body.length()<165 else 16)
 d.draw(self,d.body,x,y,w,z,PAPER)
func paragraph(s,x,y,w):
 var z=24 if s.length()<94 else (19 if s.length()<165 else 16)
 draw_multiline_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,z,-1,PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
func firefly_position(x,z,t):
 var seed_angle=float(x*157+z*97+int(g.map_id)*41)
 var gap=g.media.motion.firefly_spacing
 var px=(x+.5)*gap+sin(seed_angle*1.47)*gap*.4+.43*sin(t*.61+seed_angle)
 var pz=(z+.5)*gap+cos(seed_angle*.73)*gap*.4+.32*cos(t*.72+seed_angle)
 return g.cam.unproject_position(Vector3(px,1.,pz))

func field_lights(t):
 var gap=g.media.motion.firefly_spacing
 var center=g.cam.position-Vector3(0,14,8.4)
 var radius=ceili(g.cam.size/gap)+2
 var cx=floori(center.x/gap)
 var cz=floori(center.z/gap)
 for x in range(cx-radius,cx+radius+1):
  for z in range(cz-radius,cz+radius+1):
   var pos=firefly_position(x,z,t)
   if not Rect2(-6,-6,1292,732).has_point(pos):continue
   var phase=x*157+z*97
   var b=Color(1,.89,.54,.42+.32*sin(t*2+phase))
   draw_circle(pos,5,Color(b,.08))
   draw_circle(pos,1+posmod(phase,2),b)

var drew_minimap=false
func _draw():
 drew_minimap=false
 if g.mode in ["files","difficulty"]:
  skin.bind(self)
  moon.bind(self)
  if g.mode=="files":g.slots.draw(self)
  else:g.difficulty.draw(self)
  return
 scene_draw()
 if g.backlog.visible:g.backlog.draw(self,g)
 elif achievement_visible():draw_achievement()
 if g.mode=="win" and Time.get_ticks_msec()<g.test_hint_until:
  draw_set_transform_matrix(Transform2D.IDENTITY)
  box(18,76,154,29)
  txt(27,96,"F1  敌人已清除",16,GOLD)

# Notifications belong to this play session. Restoring titles never queues them.
var achievements=[]
var achievement_age=0.
const CARD_READY=1.78

func clear_achievements():
 achievements.clear()
 achievement_age=0.

func achievement_visible():
 if achievements.is_empty() or g.backlog.visible or g.on_title():return false
 if g.cut.active or g.cinema.active or g.mirror.visible or g.mode in ["pause","intro","reveal","files","crossing","chapter_card"]:return false
 if g.mode=="win" and g.combat.elapsed<g.combat.result_start:return false
 if g.mode in ["field","read","talk","pick"] and g.until>g.clock:return false
 return true

func tick_achievements(seconds):
 if not achievement_visible():return false
 if achievement_age==0.:
  g.stop_repeat()
  g.effect("achievement")
 achievement_age=minf(CARD_READY,achievement_age+maxf(.00001,seconds))
 queue_redraw()
 return true

func achievement_input(k):
 if not achievement_visible():return false
 g.stop_repeat()
 if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and achievement_age>=CARD_READY:
  achievements.pop_front()
  achievement_age=0.
  queue_redraw()
 return true

var awards=preload("res://scripts/awards.gd").new()
func draw_achievement():
 draw_set_transform_matrix(Transform2D.IDENTITY)
 awards.popup(self,str(achievements.front()),achievement_age)

func scene_draw():
 skin.bind(self)
 moon.bind(self)
 var t=g.clock
 var mode=g.mode
 if mode=="chapter_card" and g.chapter.narrating:
  g.intro.draw_hint(self)
  return
 if g.map_id==24 and g.world.visible:g.dojo_fire.draw(self,g)
 if mode=="chronicle":
  g.chronicle.draw(self)
  return
 if mode=="pause":
  g.field_menu.draw(self,g)
  return
 if mode not in ["talk","pick","reveal"]:skin.hint_start=-1
 if mode=="mirror_confirm":
  var place=g.interlude.DESTINATIONS[g.interlude.pending_mirror]
  skin.choices(["前往","取消"],g.sel,"mirror_confirm",false,"是否前往%s？"%place)
  return
 if mode=="bed_choice":
  skin.choices(g.bed.choices,g.sel,g.bed.key)
  return
 if mode=="recovery":
  box(328,235,624,232)
  g.dialogue.draw(self,g.texts.ui("eye_prompt"),378,302,540,26,PAPER,false)
  for i in 2:
   box(380+i*272,355,245,62,RED if i==g.sel else INK)
   txt(481+i*272,395,g.texts.ui("eye_yes" if i==0 else "eye_no"),23)
  return
 if g.lessons.awakening.active(g):
  g.lessons.awakening.view.draw(g.lessons.awakening,self)
  if mode=="systems":g.field_menu.tabs(self,g)
  return
 if mode=="assists":
  g.lessons.draw(g,self)
  return
 if mode=="gallery":
  portraits.draw(self)
  return
 if mode=="intro":
  if g.intro.light>0:box(0,0,get_viewport_rect().size.x,get_viewport_rect().size.y,Color(1,1,1,g.intro.light))
  g.intro.draw_hint(self)
  return
 if mode=="title":
  if g.until>t:
   skin.notice(g.notice,618)
  return
 if g.cinema.pics.is_empty() and mode=="talk" and g.combat.state.get("scene_image","")!="":
  art(g.combat.state.scene_image,0,0,1280,720)
 if g.cinema.pics.is_empty() and g.world.visible and g.cam.is_inside_tree():field_lights(t)
 if mode in ["talk","trap"] and not g.actions.emotes.is_empty():g.actions.draw_emotes(self)
 if mode=="crossing" or (mode in ["talk","pick","read"] and g.actions.waiting()):return
 if mode in ["title","end"]:
  for i in 128:
   box(i*10,0,10,720,Color(.025,.063,.095,.94*clampf(1.25-i*.014,0,1)))
  box(0,0,1280,38,INK)
  box(0,682,1280,38,INK)
  draw_circle(Vector2(155,231),72,Color("bb4035cf"))
  for r in [80,84]:
   draw_arc(Vector2(155,231),r,-2,2.6,80,Color(GOLD,.59),1.4,true)
  txt(96,146,"第  一  章     /     0 1",19,GOLD)
  txt(91,261,"东方年代记",91,PAPER,serif)
  rule(98,303,437)
  jewel(547,303,6,GOLD)
  txt(100,353,"郊 外 树 林    ·    室 江 镇    ·    白 玉 楼" if mode=="title" else g.texts.ui("chapter_checkpoint"),22,GOLD,serif)
  box(100,443,247,55,RED)
  jewel(127,471,6,PAPER)
  txt(150,479,"开始旅程    ENTER" if mode=="title" else "重新开始    ENTER",21)
  txt(104,545,"F9   继续旅程      J   章节选段" if mode=="title" else "F5   保存进度      ESC   返回标题",18)
  txt(104,587,"B   剧情手册" if mode=="title" else "隙间之里     第一章评价  %d"%g.combat.state.variables.get("41",0),18,DIM)
  txt(103,661,"1.05    /    Godot高清版",14,GOLD)
 elif mode=="rewards":awards.draw(self)
 elif mode=="book" and g.back=="field":
  moon.records()
 elif mode in ["chapters","book"]:moon.chapter_browser()
 elif mode=="field":
  skin.location()
  g.sys.chrome(self)
 elif mode=="task_intro":
  moon.journal.draw(moon,true)
 elif mode=="reveal":g.track.paint(self)
 elif mode in ["talk","read"]:
  var r=g.reading[g.line_no] if mode=="read" else g.item[1]
  var local_chat=mode=="read" and g.source=="field"
  if mode=="talk":skin.chapter()
  elif not local_chat and not g.passages.active:skin.title(g.texts.ui("reader"))
  if not g.controls.touch and not g.passages.active:
   if mode=="talk":skin.hint()
   elif not local_chat:txt(924,49,g.texts.ui("browse"),16,skin.paper)
  skin.talk(r[0],r[2])
 elif mode=="pick":
  box(0,0,1280,720,Color("06121b44"))
  skin.choices(g.item[1],g.sel,g.texts.line_id(g.route[g.stage][5],g.seq,g.ix-1))
 elif mode in ["battle","win","lost"]:
  g.combat.draw(self)
  g.events.draw(self)
 elif mode=="shop":g.town.panel(self)
 elif mode=="systems":g.sys.panel(self)
 elif mode=="bag":
  g.combat.inventory(self)
 elif mode=="panel":
  g.combat.panel(self)
 g.field_menu.tabs(self,g)
 if g.reward_visible():
  var reward=g.event_rewards[0]
  reward.end=t+reward.remaining
  draw_reward(reward,t)
 elif g.until>t and mode in ["field","talk","read","pick"]:
  if g.chest_reward.get("notice") == g.notice and g.chest_reward.end==g.until:
   draw_reward(g.chest_reward,t)
  else:
   skin.notice(g.notice,80)

func draw_reward(item,t):
 var remaining=item.end-t
 var age=2.2-remaining
 var fade=smoothstep(0.,.16,remaining)
 var count=("+" if item.gold else "×")+str(int(item.count))
 var value_width=font.get_string_size(count,0,-1,22).x+22.
 var width=clampf(117.+value_width+font.get_string_size(item.name,0,-1,23).x,292.,492.)
 var x=roundf(640.-width*.5)
 var y=80.-13.*(1.-smoothstep(0.,.24,age))-7.*(1.-fade)
 skin.frame(x,y+4,width,70,Color("141229"),12,false,.44*fade)
 skin.frame(x,y,width,70,Color("252345"),12,true,fade)
 var center=Vector2(x+36.,y+35.)
 draw_circle(center,29,Color(Color("fff1c9"),fade))
 draw_arc(center,30.,0.,TAU,56,Color(GOLD,fade),1.6,true)
 if item.icon!="":art(item.icon,x+14,y+13,44,44,fade)
 else:
  for i in 3:
   var p=center+Vector2(i*3-3,8-i*7)
   draw_circle(p,13,Color(Color("a35e2a"),fade))
   draw_circle(p,11,Color(GOLD,fade))
   draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),Color(Color("884a22"),fade))
 skin.frame(x+72,y-10,83,24,skin.red,8,true,fade)
 txt(x+83,y+8,item.get("caption","宝箱获得"),15,Color(PAPER,fade))
 moon.fit(item.name,x+79,y+45,width-100-value_width,23,Color(PAPER,fade))
 var tail=x+width-value_width-16
 draw_line(Vector2(tail,y+23),Vector2(tail,y+52),Color(GOLD,.43*fade),1.,true)
 txt(tail+12,y+45,count,22,Color(GOLD,fade))
 for i in 3:
  var phase=fposmod(age*1.5+i*.33,1.)
  skin.star(x+15+i*23,y+18-21*phase,2.+3.*sin(phase*PI),Color(PAPER,fade*sin(phase*PI)))

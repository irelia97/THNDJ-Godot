extends RefCounted
var h
var g
var ink:Color
var jade:Color
var gold:Color
var red:Color
var paper:Color
func bind(canvas):
 h=canvas
 g=h.g
 var c=g.media.visual.hud_theme
 ink=Color(c.ink)
 jade=Color(c.jade)
 gold=Color(c.gold)
 red=Color(c.red)
 paper=Color(c.paper)
 rose=Color(c.rose)
 mist=Color(c.mist)
func stroke(x,y,u,v,c,w=1.):
 h.draw_line(Vector2(x,y),Vector2(u,v),c,w,true)
var rose:Color
var mist:Color
func star(x,y,r,c):
 if r<1.6:
  h.draw_circle(Vector2(x,y),maxf(.45,r*.65),c)
  return
 var points=PackedVector2Array()
 for j in 8:
  points.append(Vector2(x,y)+Vector2.UP.rotated(j*PI/4)*r*(.29 if j%2 else 1.)*Vector2(.78,1.2))
 h.draw_colored_polygon(points,c)
func glow(x,y,r,c):
 for i in range(18,0,-1):
  h.draw_circle(Vector2(x,y),r*i/18.,Color(c,c.a*.019),true,-1,true)
func moon(x,y,r):
 glow(x,y,r*1.8,gold)
 var a=PackedVector2Array()
 for j in 31:a.append(Vector2(x,y)+Vector2.from_angle(1.95+j*PI/30)*r)
 for j in 31:
  var t=j/30.
  a.append(Vector2(x,y)+Vector2.from_angle(1.95+(1.-t)*PI)*r*(1.-.56*sin(t*PI)))
 h.draw_colored_polygon(a,gold)
 star(x+r*.4,y-r*.14,r*.43,paper)
func butterfly(x,y,r,angle=0.):
 var center=Vector2(x,y)
 glow(x,y,r*1.6,rose)
 for side in [-1,1]:
  for wing in [0,1]:
   var poly=PackedVector2Array([center])
   var v=Vector2(side*(1. if wing==0 else .68),-.96 if wing==0 else .52)
   for j in 21:
    var t=j*PI/20.
    var pos=v*sin(t)+v.orthogonal()*.25*sin(2*t)
    poly.append(center+pos.rotated(angle)*r)
   h.draw_colored_polygon(poly,rose if wing==0 else mist)
   h.draw_polyline(poly,Color(paper,.93),1.,true)
  h.draw_line(center,center+Vector2(side*.32,-.72).rotated(angle)*r,gold,1.,true)
 star(x,y,r*.29,paper)
func frame(x,y,w,d,c,r=9,bright=false,opacity=1.,tip=null):
 var a=PackedVector2Array()
 var colors=PackedColorArray()
 var radius=minf(minf(w,d)*.49,maxf(r,minf(d*.3,16.)))
 for corner in 4:
  if tip!=null:
   var edge=0 if tip.y<y else 2 if tip.y>y+d else 1 if tip.x>x+w else 3
   if edge==corner:
    var horizontal=edge in [0,2]
    var axis=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP][edge]
    var half_span=(w if horizontal else d)*.5-radius
    var span=minf(16.,half_span*.7)
    var mid=Vector2(x+w*.5,y+d*.5)+Vector2(axis.y,-axis.x)*((d if horizontal else w)*.5)
    mid+=axis*clampf((tip-mid).dot(axis),span-half_span,half_span-span)
    if span>1.:
     for side in [-1,1]:
      var start=mid+axis*side*span
      var ctrl=mid+axis*side*span*.35
      for i in range(0 if side<0 else 1,9):
       var t=i/8. if side<0 else 1.-i/8.
       a.append(start.lerp(ctrl,t).lerp(ctrl.lerp(tip,t),t))
       colors.append(c.lerp(mist,.32*(1.-(mid.y-y)/d)))
  var center=Vector2(x+(w-radius if corner in [0,1] else radius),y+(radius if corner in [0,3] else d-radius))
  for j in 10:
   var p=center+Vector2.from_angle((corner-1+j/9.)*PI*.5)*radius
   a.append(p)
   var shade=c.lerp(rose if c==red else mist,.32*(1.-(p.y-y)/d))
   colors.append(Color(shade,shade.a*opacity))
 h.draw_polygon(a,colors)
 a.append(a[0])
 h.draw_polyline(a,Color(gold if bright else mist,(.87 if bright else .54)*opacity),1.35,true)
func ribbon(x,y,w,d,c,selected):
 # A straight text baseline and bounded ends leave room for long labels.
 var edge=minf(d*.25,w*.08)
 var points=PackedVector2Array([Vector2(x,y+d*.5),Vector2(x+edge,y+1),Vector2(x+w-edge,y+1),
  Vector2(x+w,y+d*.5),Vector2(x+w-edge,y+d-1),Vector2(x+edge,y+d-1)])
 var left=Color("8b304c") if selected else c
 var right=Color("592141") if selected else ink
 h.draw_polygon(points,PackedColorArray([left,left,right,right,right,left]))
 points.append(points[0])
 h.draw_polyline(points,Color(gold if selected else mist,.86),1.15,true)
 if selected:
  stroke(x+edge,y+1,x+minf(w*.48,132.),y+1,Color("ffe4af"),1.6)
  h.jewel(x+w-edge-3,y+d*.5,3,gold)
func drift(x,y,w,d,n):
 for j in n:
  var t=g.clock*g.media.visual.hud_theme.drift+j*3.7
  var u=x+fposmod(j*93.8+t*7,w)
  var v=y+d*(.5+.42*sin(j*7.2+t*.48))
  if j%5==0:
   var petal=PackedVector2Array()
   for k in 12:petal.append(Vector2(u,v)+(Vector2.from_angle(k*TAU/12)*Vector2(7,2.8)).rotated(sin(t*.62)))
   h.draw_colored_polygon(petal,Color(rose,.73))
  else:star(u,v,2.+1.8*sin(t),Color(paper,.69))
func blossom(x,y,r,c):
 for i in 5:
  var v=Vector2.UP.rotated(i*TAU/5.)
  h.draw_circle(Vector2(x,y)+v*r*.58,r*.44,c,true,-1,true)
 h.draw_circle(Vector2(x,y),r*.26,ink)
var chapter_key=""
var chapter_start=-1
func notice(text,y):
 var w=clampf(h.font.get_string_size(text,0,-1,20).x+90.,240.,1050.)
 var x=(1280.-w)*.5
 frame(x,y,w,48,Color("0b1e30fa"),10,true)
 moon(x+26,y+24,12)
 h.moon.fit(text,x+51,y+31,w-67,20,paper)

func chapter_alpha(key,now):
 if chapter_key!=key or chapter_start==-1:
  chapter_key=key
  chapter_start=now
 var hold=g.media.motion.chapter_seconds
 return 1.-smoothstep(hold,hold+maxf(.01,g.media.motion.chapter_fade),(now-chapter_start)*.001)
func chapter_label():
 var back=g.combat.state.get("side_return",[])
 var row=g.route[g.stage if back.is_empty() else int(back[0])]
 if row[5] in [g.interlude.DESERT,g.interlude.TOWN] or g.interlude.detail.rooms.has(str(g.map_id)) or g.map_id in [36,37,43,44,45]:return "第二章   /   "+g.texts.chapter(row)
 return g.texts.ui("chapter_one")+"   /   "+g.texts.chapter(row)

func chapter(offset=0):
 # Dialogue and exploration share one timer, even across events with the same title.
 var label=chapter_label()
 var alpha=chapter_alpha(label,Time.get_ticks_msec())
 if alpha>0:title(label,alpha,offset)
 return alpha
func title(s,opacity=1.,offset=0):
 var w=clampf(h.serif.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+84,195,610)
 frame(30,23+offset,w,40,ink,9,false,opacity)
 var old_gold=gold
 var old_paper=paper
 gold.a*=opacity
 paper.a*=opacity
 moon(54,42+offset,15)
 h.txt(75,50+offset,s,18,paper,h.serif)
 h.jewel(30+w-17,43+offset,3,gold)
 gold=old_gold
 paper=old_paper
var targets=JSON.parse_string(FileAccess.get_file_as_string("res://assets/line_targets.json"))
var last_box=Rect2()
var last_tip=Vector2.ZERO
var hint_start=-1
var hint_stage=-1
func hint_alpha(now):
 if hint_stage!=g.stage or hint_start<0:
  hint_stage=g.stage
  hint_start=now
 var seconds=(now-hint_start)*.001
 return 1.-smoothstep(g.media.motion.story_hint_seconds,g.media.motion.story_hint_seconds+maxf(.01,g.media.motion.story_hint_fade),seconds)
func hint():
 var opacity=hint_alpha(Time.get_ticks_msec())
 if opacity<=0:return
 var style=StyleBoxFlat.new()
 style.bg_color=Color(ink,ink.a*opacity)
 style.set_corner_radius_all(20)
 style.set_border_width_all(1)
 style.border_color=Color(mist,.6*opacity)
 h.draw_style_box(style,Rect2(1043,23,204,40))
 h.txt(1064,49,g.texts.ui("story_keys"),16,Color(paper,opacity))
func layout(body,face,label):
 var size=23
 var limit=455
 var lines=1
 var longest=0.
 while true:
  var pen=0.
  longest=0.
  lines=1
  for c in body:
   var dx=g.dialogue.width(c,size)
   if c=="\n" or pen+dx>limit:
    longest=maxf(longest,pen)
    lines+=1
    pen=0.
   if c!="\n":pen+=dx
  longest=maxf(longest,pen)
  if lines<=5 or size<=14:break
  size-=1
 var width=clampi(ceili(longest)+1,maxi(146,mini(390,label.length()*22+40)),limit)
 var height=maxi(132 if face else 68,lines*roundi(size*1.36)+36)
 return [width,height,size,lines]
func speaker(name):
 if g.mode=="talk":
  if g.combat.state.get("scene_image","")!="" or (g.stage==28 and g.ix>=g.seq.size()-3):return null
  if is_instance_valid(g.track.highlight) and not g.track.highlight.visible and g.track.highlight in g.party and g.track.highlight.position==g.player.position:return g.player
  return g.track.highlight
 if g.mode=="read" and (g.passages.active or g.source=="field"):
  var key=g.texts.book_id(g.reading_event,g.line_no)
  var who=targets.get(key,"")
  var ids=g.interlude.detail.voices.get(g.reading_event,[])
  if g.line_no<ids.size():who=ids[g.line_no]
  if who=="0":who=g.reading_event.get_slice("/",1)
  if who.is_valid_int() and int(who)<0:
   var idx=-int(who)-1
   if idx<g.party.size() and g.party[idx].visible:return g.party[idx]
   if idx<g.party.size() and g.party[idx].position==g.player.position:return g.player
   return null
  for npc in g.npcs:
   if npc[1].get_slice("/",1)==who:return npc[2]
 return null
func anchor(name):
 if g.mode in ["battle","win","lost"]:
  for i in g.combat.state.team.size():
   var unit=g.combat.state.team[i]
   if name==unit.name or (name!="" and unit.name.ends_with(name)):
    var rect=g.combat.party_rect(i)
    return [Vector2(rect.get_center().x,rect.position.y),Vector2(rect.get_center().x,rect.end.y-5)]
  for i in g.combat.state.foes.size():
   if name==g.combat.state.foes[i].name:
    var p=g.combat.point(i)
    return [p-Vector2(0,125),p+Vector2(0,34)]
  return []
 var node=speaker(name)
 if not is_instance_valid(node) or not node.is_visible_in_tree():return []
 var sprite=node.get_child(1)
 var foot=g.cam.unproject_position(node.global_position)
 var head=g.cam.unproject_position(sprite.global_position)
 head.y-=sprite.texture.get_height()*.125*sprite.pixel_size*720./g.cam.size
 if g.mode=="talk" and node in g.party and g.actions.at_home_desk():
  # Leave the monitor visible above the two actors.
  head.y=minf(head.y,g.cam.unproject_position(Vector3(13.,0.,10.)).y)
 if foot.x<0 or foot.x>1280 or foot.y<0 or head.y>720:return []
 return [head,foot]
# Align visible shoulders to the inner gold edge even on padded atlases.
var portrait_bounds={}
func portrait_rect(file,right,bottom,side):
 var texture=g.artwork(file)
 if not portrait_bounds.has(file):
  var im=texture.get_image()
  var edge=im.get_height()
  while edge>0:
   var count=0
   for x in im.get_width():
    if im.get_pixel(x,edge-1).a>.25:count+=1
    if count>=3:break
   if count>=3:break
   edge-=1
  portrait_bounds[file]=float(edge)/im.get_height() if edge else 1.
 var size=texture.get_size()
 var q=size*minf(side/size.x,side/size.y)
 return Rect2(Vector2(right-(side+q.x)*.5,bottom-q.y*portrait_bounds[file]),q)

func talk(name,portrait):
 var d=g.dialogue
 d.sync(g)
 if portrait=="" and not g.hd.is_empty() and g.mode in ["talk","read"]:
  portrait=g.visitors.portrait(g.route[g.stage][5] if g.mode=="talk" else g.reading_event,name,g.item[1][1] if g.mode=="talk" else g.reading[g.line_no][1])
 var face=portrait!=""
 var label=g.texts.text("speaker/"+name,name) if name!="" else ""
 var info=layout(d.body,face,label)
 var width=info[0]
 var height=info[1]
 var z=info[2]
 var portrait_size=212 if face else 0
 var w=width+57+portrait_size
 var target=anchor(name)
 # Leave the central formation unobscured during the dojo exchange.
 if (g.stage in [14,15,16,30] or (g.stage==28 and g.ix>=18)) and g.mode=="talk":target=[]
 var x=(1280.-w)*.5
 var y=680.-height
 var below=false
 last_tip=Vector2.ZERO
 if not target.is_empty():
  var head=target[0]
  below=head.y-height<maxi(115,portrait_size-height+46)
  # Keep the director in view between the desk and the visitors.
  if g.stage==22 and g.map_id==22 and g.mode=="talk" and speaker(name) in [g.player,g.track.cast.get("3")]:below=true
  var tip=target[1]+Vector2(0,8) if below else head-Vector2(0,5)
  x=clampf(tip.x-w*.5,20.,1260.-w)
  if below:x=clampf(tip.x-48,20.,1260.-w)
  y=tip.y+32 if below else tip.y-height-22
  if g.mode in ["battle","win","lost"]:
   x=clampf(tip.x-w-58,20.,1260.-w)
   y=clampf(tip.y-height*.5+32,116.,686.-height)
   tip+=Vector2(-36,32)
  y=clampf(y,99.,698.-height)
  last_tip=tip
 last_box=Rect2(x,y,w,height)
 frame(x,y+4,w,height,Color("070b19"),12,false,.42)
 frame(x,y,w,height,Color("0c192cf9"),12,true,1.,last_tip if not target.is_empty() and not last_box.has_point(last_tip) else null)
 if face:h.draw_texture_rect(g.artwork(portrait),portrait_rect(portrait,x+width+37+portrait_size,y+height-1,portrait_size),false)
 if label!="":
  var span=clampi(label.length()*23+63,123,w-portrait_size-28)
  var start=x+w-portrait_size-span-15 if below and last_tip.x<x+w*.5 else x+15
  ribbon(start,y-23,span,39,red,true)
  butterfly(start+9,y-11,10,-.4)
  d.draw(h,label,start+15,y+4,span-30,mini(21,int((span-30)/maxi(1,label.length()))),paper,false,true)
 var line=roundi(z*1.36)
 d.draw(h,d.body,x+29,y+(height-(info[3]-1)*line)*.5+z*.42,width,z,paper)
 if g.mode in ["talk","read"] and not g.backlog.visible:
  var p=Vector2(x+width+18.,y+height-14.+1.6*sin(g.clock*4.))
  h.draw_polyline(PackedVector2Array([p+Vector2(-5,-3),p+Vector2(0,2),p+Vector2(5,-3)]),gold,2.,true)
func fit(s,w,z,height):
 while z>11:
  var lines=1
  var pen=0.
  for c in s:
   var dx=g.dialogue.width(c,z)
   if c=="\n" or pen+dx>w:
    lines+=1
    pen=0.
   if c!="\n":pen+=dx
  if z+(lines-1)*roundi(z*1.36)<=height:break
  z-=1
 return z
func choice_rect(count,i,active):
 var grow=40 if active else 0
 return Rect2(386-grow,360-(count-1)*32-26.5+i*64,508+2*grow,53)

func choice_at(pos,count,selected):
 for i in count:
  if choice_rect(count,i,i==selected).has_point(pos):return i
 return -1

func choices(items,sel,key,battle=false,question=""):
 var origin=choice_rect(items.size(),0,false).position
 var y=origin.y
 var x=origin.x
 if not battle:
  h.box(0,0,1280,720,Color("03141988"))
  g.dialogue.draw(h,question if question!="" else g.texts.ui("choice"),x,y-29,508,26,paper,false,true)
  glow(640,352,307,jade)
  for r in [278,284]:
   h.draw_arc(Vector2(640,355),r,0,TAU,120,Color(mist,.23),1.,true)
  moon(640,y-103,30)
  for i in 12:
   var p=Vector2(640,355)+Vector2.from_angle(i*PI/6+g.clock*.035)*281
   star(p.x,p.y,7,gold)
  drift(275,130,724,489,52)
 for i in items.size():
  var active=sel==i
  var rect=choice_rect(items.size(),i,active)
  var top=rect.position.y
  ribbon(rect.position.x,top,rect.size.x,rect.size.y,red if active else ink,active)
  if active:butterfly(x+13,top+21+sin(g.clock*3)*3,19,-.3)
  var label=g.texts.text(key+"/"+str(i),items[i])
  g.dialogue.draw(h,label,x+48,top+34,412,fit(label,412,23,39),paper,false,true)
  h.jewel(x+479,top+26,5 if active else 3,gold)
var map_key=-1
var map_start=-1
func map_alpha(id,now):
 if map_key!=id:
  map_key=id
  map_start=now
 var hold=g.media.motion.map_seconds
 return 1.-smoothstep(hold,hold+maxf(.01,g.media.motion.map_fade),(now-map_start)*.001)
func location():
 var alpha=map_alpha(g.map_id,Time.get_ticks_msec())
 var stacked=g.mode=="field" and chapter()>0
 if alpha>0:title(h.moon.travel_area(g.map_id),alpha,50 if stacked else 0)
func hotkey(x,y,key):
 frame(x,y,26,24,jade,5)
 h.txt(x+7,y+18,key,15,paper)
func field(sys):
 var center=Vector2(1172,111)
 for item in [[89,gold],[87,ink],[80,jade]]:
  h.draw_circle(center,item[0],item[1],true,-1,true)
 var scale=minf(106./g.m.w,106./g.m.h)
 var origin=center-Vector2(g.m.w,g.m.h)*scale*.5
 for k in g.m.zone:
  if g.town.vendor>=0 and g.passages.rim(g,k):continue
  var pos=origin+Vector2(int(k)%int(g.m.w),floor(k/g.m.w))*scale
  if pos.distance_to(center)<76:h.box(pos.x,pos.y,scale+.35,scale+.35,mist)
 var point=g.at(g.cell)
 var here=origin+Vector2(point.x,point.z)*scale
 if g.mode=="field" and not g.walk.is_empty():
  var line=PackedVector2Array([here])
  for k in g.walk:
   var step=g.at(k)
   line.append(origin+Vector2(step.x,step.z)*scale)
  h.draw_polyline(line,ink,3.5,true)
  h.draw_polyline(line,gold,1.6,true)
 h.draw_circle(here,6,ink,true,-1,true)
 h.draw_circle(here,4,gold,true,-1,true)
 if g.town.next_gate>=0 or g.map_id==g.route[g.stage][0] or g.map_id==32:
  var aim=g.at(g.goal)
  var dot=origin+Vector2(aim.x,aim.z)*scale
  var objective=Color(g.media.visual.hud_theme.objective)
  var gap=dot.distance_to(here)
  if gap<12:
   # Keep the player visible inside the marker even on very large maps.
   var radius=7.+gap*.5
   var middle=here.lerp(dot,.5)
   h.draw_arc(middle,radius,0,TAU,48,ink,4,true)
   h.draw_arc(middle,radius,0,TAU,48,objective,2.2,true)
   if gap>.1:h.draw_circle(middle+here.direction_to(dot)*radius,3,objective,true,-1,true)
  else:
   h.draw_circle(dot,6,ink,true,-1,true)
   h.draw_circle(dot,4.5,objective,true,-1,true)
 for i in 40:
  var ray=Vector2.from_angle(i*TAU/40.)
  stroke(center.x+ray.x*81,center.y+ray.y*81,center.x+ray.x*85,center.y+ray.y*85,Color(gold,.68),1.)
 for i in 4:
  var tip=center+Vector2.UP.rotated(PI*.5*i)*88
  celestial(tip,i)
func celestial(p,i):
 # North, east, south, west.
 h.draw_circle(p,12,ink,true,-1,true)
 h.draw_arc(p,11.5,0,TAU,48,gold,1.2,true)
 if i==3:
  var horizon=p+Vector2(0,2)
  for ray in 5:
   var v=Vector2.LEFT.rotated(.22+ray*(PI-.44)/4.)
   h.draw_line(horizon+v*7.1,horizon+v*9.3,Color("ffdf86"),1.4,true)
  var disk=PackedVector2Array()
  for j in 33:disk.append(horizon+Vector2.LEFT.rotated(PI*j/32.)*5.9)
  h.draw_colored_polygon(disk,Color("ffb43d"))
  h.draw_arc(horizon,5.9,PI,TAU,33,Color("fff3a7"),1.2,true)
  for j in 3:
   var v=Vector2(8.-j*2.6,0)
   var mid=horizon+Vector2(0,j*2.5)
   h.draw_line(mid-v,mid+v,Color("ffe7a1") if not j else Color("ff9945"),1.3,true)
 elif i==0:
  for j in 10:
   h.draw_circle(p,10.7-j*.4,Color("ff9e302b"),true,-1,true)
  h.draw_circle(p,8,Color("ffb037"),true,-1,true)
  h.draw_circle(p,7.1,Color("ffed98"),true,-1,true)
  h.draw_circle(p+Vector2(-1,-1),5.6,Color("fffacd"),true,-1,true)
 else:
  h.draw_circle(p,8,Color("e4efff"),true,-1,true)
  if i==1:
   h.draw_circle(p+Vector2(3.6,-2.2),7.1,ink,true,-1,true)
  else:
   h.draw_circle(p+Vector2(-3,-2),2,Color("b5cdee"),true,-1,true)
   h.draw_circle(p+Vector2(2,3),1.4,Color("b5cdee"),true,-1,true)
# Archive medallions. Cache the engraved gold silhouettes at 3x display size.
var archive_art={}
const ARCHIVE_SIGNS=[
 '<path d="M18 59Q4 56 9 42Q1 27 18 23Q24 8 39 15Q51 4 64 15Q81 11 85 27Q100 34 91 48Q91 62 74 62Q65 75 49 67Q32 76 26 61Z"/><ellipse cx="35" cy="80" rx="9" ry="6"/><circle cx="21" cy="91" r="4"/>',
 '<path d="M6 32L18 15L41 9L83 29L95 52L87 72L30 91Z"/><path fill="#7c4325" d="M9 34L36 42L30 55L30 87ZM31 88L43 61L61 64L86 71ZM60 63L73 35L92 53L86 70Z"/><path fill="none" d="M8 32L35 41L46 21L80 30M18 16L46 21L40 10M35 42L58 47L74 35L50 38ZM35 42L30 55L45 62L60 64L58 47"/>',
 '<path d="M5 57L65 14L95 38V47L36 91L5 66Z"/><path fill="#673b26" d="M5 56L65 12L95 37L36 81Z"/><path fill="none" d="M13 56L65 18L88 37L36 75ZM39 47L47 38L56 43L50 53ZM50 53L60 46L66 50L55 58Z"/>',
 '<path fill="#754227" d="M4 65L22 25L52 39L91 27L96 77L48 84Z"/><path d="M10 61L25 19Q45 16 52 32Q63 18 86 23L88 69Q60 66 48 80Q38 67 10 61Z"/><path stroke="#b67739" fill="none" d="M48 78L52 33M26 32Q38 30 46 40M23 41Q35 40 43 48M20 50Q32 49 40 57M60 40Q70 33 80 34M59 48Q68 42 80 43M58 57Q68 51 81 52"/>',
 '<path fill="#7d4223" d="M27 4H73V40L50 54L27 40Z"/><path d="M39 4H61V46L50 54L39 46Z"/><path stroke="#794423" d="M47 14H53M47 25H53M47 36H53"/><circle cx="50" cy="55" r="5"/><path d="M50 50L58 65L77 68L63 80L66 96L50 88L34 96L37 80L23 68L42 65Z"/><path fill="#824524" stroke="none" d="M50 53V76L58 66ZM50 76L75 69L62 80ZM50 76L65 94L50 87ZM50 76L36 94L38 79ZM50 76L26 69L42 66Z"/>',
 '<rect x="14" y="6" width="72" height="88" rx="9" fill="#733f29"/><circle cx="50" cy="35" r="17"/><path d="M24 80Q28 56 50 56T76 80Z"/>'
]
func emblem(i,p):
 if not archive_art.has(i):
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240" viewBox="0 0 100 100"><defs><linearGradient id="g" x2=".65" y2="1"><stop stop-color="#fff7ca"/><stop offset=".53" stop-color="#f9cd72"/><stop offset="1" stop-color="#a76327"/></linearGradient></defs><g fill="url(#g)" stroke="#ffe4a0" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round">'+ARCHIVE_SIGNS[i]+'</g></svg>'
  var icon=Image.new()
  if icon.load_svg_from_string(svg)!=OK:return
  icon.generate_mipmaps()
  archive_art[i]=ImageTexture.create_from_image(icon)
 glow(p.x,p.y,26,rose)
 h.draw_texture_rect(archive_art[i],Rect2(p-Vector2(20,20),Vector2(40,40)),false)

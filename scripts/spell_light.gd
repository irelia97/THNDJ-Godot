extends RefCounted
# Sample the same 40 Hz clock as the MOD cells. Never consume combat RNG.
const AURA={"b妖梦.png":"ffffff","b幽幽子.png":"c18aff","b黑衣人1.png":"100921","b蜂后.png":"36ffdf","b鲤鱼王.png":"ff502d","b魔剑.png":"ab8bff","b冰霜巨龙.png":"72dfff"}
var review=preload("res://scripts/skill_stage.gd").new()
var director=preload("res://scripts/director_fx.gd").new()
var iaido=preload("res://scripts/iaido.gd").new()
var treasures=preload("res://scripts/treasures.gd").new()
var volcano=preload("res://scripts/volcano.gd").new()
var eruption=preload("res://scripts/eruption.gd").new()
var phoenix=preload("res://scripts/phoenix.gd").new()
const TONES={
 "fire":"ff8639","moon":"a99bff","jade":"54f5c6","steel":"9aeaff",
 "sakura":"ff96ca","water":"51baff","earth":"ffc05e","venom":"b6ed56",
 "void":"a87aff","prism":"fff4ae","wind":"73e9dd","frost":"bafaff"
}
var contact_fx=preload("res://scripts/trio_fx.gd").new()
var night=preload("res://scripts/night_spells.gd").new()
const CUSTOM_IMPACT=[6,15,16,17,35,40,41,42,307,312,313,321,322,323,325,326,327,330,333]

func family(id):
 match id:
  1,2,3,5,6,8,9,11,12,27,35,301,390:return "fire"
  4,7,10,13,29,40,300,321:return "jade"
  15,23,31,48,331,333:return "prism"
  16,17,22,33,42:return "moon"
  25,302,304,327,433,1310:return "earth"
  37,38,39,41,309,310,311,312,313,326,328,329,1048:return "steel"
  314,315,316,317,318,319:return "sakura"
  303,320,392,616,617:return "venom"
  306,307,323,324,430:return "water"
  305,322,393:return "wind"
  431,432:return "frost"
 return "void"

func bind(b,first,a,targets,skill,start,lead,parity,queue):
 if first>=b.tracks.size() or targets.is_empty():return
 var id=int(skill.id)
 var label=b.g.texts.skill(id,skill.name) if a.actor else b.g.texts.text("enemy_skill/%d"%id,skill.name)
 var until=start
 for j in range(first,b.tracks.size()):until=maxi(until,b.tracks[j].end_tick)
 # Tie the title to the scheduled action, including original effects without a light.
 b.tracks[first].title=[start,until,label.get_slice("\\u[",0).strip_edges(),a.actor]
 var hits=[]
 for hit in skill.hits:hits.append(lead+2*int(hit[0])+parity)
 if hits.is_empty():hits.append(lead)
 if b.g.hd.is_empty():
  # Keep original-art playback on the same clock without enabling HD drawing.
  var root=b.tracks[first]
  until=maxi(until,start+hits[-1]+1)
  root.title[1]=until
  root.end_tick=maxi(root.end_tick,until)
  b.SCORE.prepare(root,{"id":id,"start":start,"end":until,"hits":hits})
  return
 var end=start
 var dash=id in [38,310]
 var blade=(a.actor and int(a.id)==5 and id in [37,38,39]) or (not a.actor and a.img=="b妖梦.png" and id in [309,310,311])
 var duel=not a.actor and a.img=="b幽幽子.png" and id in range(314,320)
 var pair=a.actor and id==48
 var points=[]
 for i in targets.size():
  var u=targets[i]
  var pos=b.unit_anchor(u)
  if not u.actor:pos.y-=b.foe_height(u)*.42
  points.append([pos,queue.any(func(q):return q[0]==i and q[2]!=null)])
 for j in range(first,b.tracks.size()):
  var track=b.tracks[j]
  if id==302 and j==first and b.opponents.handles(a):
   track.pos.y-=b.foe_height(a)*.265
  if id==12 and track.id=="117":
   var center=Vector2.ZERO
   for victim in targets:center+=b.body_foot(victim)-Vector2(0,b.body_height(victim)*.48)
   track.pos=center/targets.size()+Vector2(0,64)
  var fog=id in [16,17] and track.id in ["120","128"]
  if fog:track.moon_fog=true
  if (id in CUSTOM_IMPACT and track.id not in ["190","191"] and not fog) or (id==332 and track.at==start and lead>0):track.custom_impact=true
  if a.actor and int(a.id) in [2,4] and id in [22,23,25,27,29,31,33]:track.treasure=true
  if id==31 and track.has("treasure") and track.at>start:
   var finish=start+hits[-1]+14
   track.rainbow_speed=float(track.end_tick-track.at)/(finish-track.at)
   track.end_tick=finish
  if id==8 and a.actor and int(a.id) in [1,3]:
   track.volcano=true
   track.end_tick=maxi(track.end_tick,start+hits[-1]+4)
  if id==5 and a.actor and int(a.id) in [1,3]:
   track.eruption=true
   # Keep the visual tail alive after the MOD damage cue.
   if j==first:track.end_tick=maxi(track.end_tick,start+hits[0]+68)
  if duel and id==315 and j==first:track.end_tick=maxi(track.end_tick,start+hits[-1]+22)
  end=maxi(end,track.end_tick)
  if blade or duel or (pair and track.id=="203"):track.iaido=true
  if dash:track.quickdraw=true
  if id==300:track.spirit_charge=true
  if id==4 and a.actor and int(a.id) in [1,3]:track.xufu=true
  if id==3 and a.actor and int(a.id) in [1,3] and j>first:track.curse_fire=true
  if id==1 and a.actor and int(a.id) in [1,3]:
   track.phoenix_hit=start+hits[0]
   track.custom_impact=true
   if j==first:
    track.end_tick=maxi(track.end_tick,start+hits[-1]+22)
    end=maxi(end,track.end_tick)
   else:track.sound=false
 if id==328:
  end=maxi(end,start+hits[-1]+10)
  b.tracks[first].end_tick=end
 b.tracks[first].title[1]=end
 var origin=b.unit_anchor(a)
 if id==42 and a.actor:origin=b.body_foot(a)-Vector2(0,b.body_height(a)*.53)
 if not a.actor:origin.y-=b.foe_height(a)*.42
 b.tracks[first].light={"volcano":b.tracks[first].has("volcano"),"eruption":b.tracks[first].has("eruption"),"xufu":b.tracks[first].get("xufu",false),"phoenix":b.tracks[first].has("phoenix_hit"),"origin":origin,"points":points,"id":id,"hits":hits,"end":end,"kind":family(id),"dash":dash,"actor":a,"start":start}

 if b.tracks[first].has("phoenix_hit"):
  var light=b.tracks[first].light
  var bounds=Rect2(b.body_foot(targets[0]),Vector2.ZERO)
  for victim in targets:bounds=bounds.expand(b.body_foot(victim))
  light.ground=bounds.get_center()
  light.radius=bounds.size*.5+Vector2(116.,53.)
 if b.tracks[first].has("eruption"):
  var feet=[]
  for target in targets:
   var foot=b.unit_anchor(target)
   if b.state.foes.size()==1 and b.stage_layout()==null:foot.y=363.
   foot.y+=b.foe_height(target)*.055
   feet.append(foot)
  b.tracks[first].light.feet=feet
 if b.tracks[first].has("volcano"):
  b.tracks[first].light.rain=volcano.scatter()
 if b.tracks[first].has("treasure"):
  var light=b.tracks[first].light
  light.treasure=true
  light.targets=targets
  for i in targets.size():
   light.points[i][0]=b.body_foot(targets[i])-Vector2(0,b.body_height(targets[i])*.48)
 if blade or duel or pair:
  var light=b.tracks[first].light
  light.iaido=blade
  light.director=duel
  if duel and id==317:light.petals=director.blossom_field()
  light.pair=pair
  light.targets=targets
  for j in targets.size():
   light.points[j][0]=b.body_foot(targets[j])-Vector2(0,b.body_height(targets[j])*.48)
 if not targets.is_empty():
  var contacts=[]
  for hit in skill.hits:
   var connected=[]
   for event in queue:
    if event[1]==hit[0] and event[2]!=null:connected.append(event[0])
   contacts.append(connected)
  b.tracks[first].light.contacts=contacts

 if a.actor and (review.CAST.get(id)==int(a.id) or review.REDO.get(id)==int(a.id)):
  var light=b.tracks[first].light
  light.review=true
  light.targets=targets
  for j in targets.size():
   light.points[j][0]=b.body_foot(targets[j])-Vector2(0,b.body_height(targets[j])*.48)
  for j in range(first,b.tracks.size()):
   if not b.tracks[j].get("moon_fog",false):b.tracks[j].custom_impact=true

 review.arrange(b,b.tracks[first].light,first,skill,targets)
 b.SCORE.prepare(b.tracks[first])
 if preload("res://scripts/combat_layers.gd").replaces_sound(id):
  for j in range(first,b.tracks.size()):b.tracks[j].sound=false

func active_title(b) -> Array:
 var now=b.elapsed*40.
 for track in b.tracks:
  if track.has("title") and now>=track.title[0] and now<track.title[1]:return track.title
 return []

func draw_title(b,h,dy=0):
 var entry=active_title(b)
 if entry.is_empty() or entry[2]=="":return
 var ink=Color("a4f4ed") if entry[3] else Color("ffb3a5")
 var font=b.ring.bold_font(h)
 var size=23
 while size>14 and font.get_string_size(entry[2],0,-1,size).x>562.:size-=1
 var width=clampf(ceilf(font.get_string_size(entry[2],0,-1,size).x)+82.,204.,644.)
 var x=640.-width*.5
 b.ring.decor.panel(h,x,12+dy,width,47,true)
 h.jewel(x+21,35+dy,5,ink)
 h.jewel(1280.-x-21,35+dy,5,ink)
 h.draw_string(font,Vector2(x,35+dy+size*.38),entry[2],HORIZONTAL_ALIGNMENT_CENTER,width,size,ink)

func current(b):
 for t in b.tracks:
  if t.has("light") and b.elapsed*40.>=t.light.start and b.elapsed*40.<t.light.end:return t.light
 return null

func streak(h,a,z,c,width,alpha):
 for n in [5.,2.,1.]:
  h.draw_line(a,z,Color(c,alpha*(.065 if n==5. else .26 if n==2. else .94)),width*n,true)

func cut(h,p,c,angle,age,span):
 if age<0 or age>=14:return
 var axis=Vector2.from_angle(angle)*span
 var a=p-axis*(1.-smoothstep(4.,14.,age))
 var z=p+axis*(2.*smoothstep(-1.,3.,age)-1.)
 var fade=1.-age/14.
 streak(h,a,z,c,4.,fade)
 streak(h,a,z,Color.WHITE,1.5,fade)
 for j in 8:
  var d=Vector2.from_angle(j*2.4+angle)
  h.draw_line(p+d*age*3.,p+d*(age*3.+12.*fade),Color(c,fade),1.7,true)

func background(b,h,f):
 var t=b.elapsed*40.-f.start
 var a=smoothstep(0.,12.,t)*smoothstep(0.,17.,f.end-f.start-t)
 var c=Color(TONES[f.kind])
 if f.id in [330,332,333]:
  var dark=smoothstep(0.,5.,t)*(1.-smoothstep(f.hits[-1]+1.,f.end-f.start,t))
  h.draw_rect(Rect2(0,0,1280,720),Color(0.,0.,0.,dark))
  return
 var strength=.39 if f.dash else (.31 if f.kind in ["moon","void","sakura"] else .16)
 if f.id==331:strength=.74
 h.draw_rect(Rect2(0,0,1280,720),Color(.025,.025,.095,strength*a))
 review.floor_light(b,h,f,t)
 review.signature(b,h,f,t)
 if f.get("review",false):
  review.stage(b,h,f,t,a)
  return
 if f.actor.actor and f.id==35:return
 if not f.get("articulated",false) and not f.get("vehicle",false):contact_fx.charge_field(h,f,t)
 if f.actor.actor and f.id in [16,17]:
  review.tide(h,f,t,a)
  return
 if f.get("director",false) or f.get("pair",false):
  director.background(b,h,f,t,a)
  return
 if f.get("iaido",false):
  h.draw_rect(Rect2(0,0,1280,720),Color(.026,.018,.088,(.18 if f.dash else .41)*a))
  return
 if f.phoenix:
  h.draw_rect(Rect2(0,0,1280,720),Color(.08,.015,.05,.23*a))
  return
 if f.get("treasure",false):
  treasures.draw(b,h,f,t,false)
  return
 if f.get("volcano",false):
  volcano.field(b,h,f,t,false)
  return
 if f.get("eruption",false):
  eruption.field(h,f,t,false)
  return
 if f.get("xufu",false):
  xufu(b,h,f,t,false)
  return
 if f.id==300:
  spirit_charge(b,h,f,t,false)
  return
 if f.kind in ["jade","wind"] or f.id in CUSTOM_IMPACT:return
 var p=f.origin
 var charge=clampf(t/maxf(1.,f.hits[0]),0.,1.)
 h.skin.glow(p.x,p.y,98.,Color(c,a*.92))
 for j in 16:
  var phase=fposmod(j*.618+t*.018,1.)
  var d=Vector2.from_angle(j*2.4+t*.038)
  var q=p+d*(12.+(1.-phase)*80.)
  h.draw_line(q,q+d*8.,Color(c,a*sin(PI*phase)*(1.-charge)),2.,true)
 if f.id==3 and f.actor.actor and int(f.actor.id) in [1,3]:phoenix.curse_fire(b,h,f,t,false)
 if f.kind=="sakura":
  for k in 38:
   var q=Vector2(fposmod(k*137.+t*2.7,1230.),fposmod(k*74.+t*(1.1+k%3*.3),600.))
   var d=Vector2.from_angle(k+t*.11)
   h.draw_colored_polygon(PackedVector2Array([q+d*7.,q+d.orthogonal()*3.,q-d*5.,q-d.orthogonal()*2.]),Color(c,a*.79))

func swordsman(b,h,f,t,c):
 var side=1. if f.actor.actor else -1.
 var home=b.body_foot(f.actor)
 var standing=b.body_height(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var tex=b.poses.dojo(0)
 var dim=tex.get_size()*(standing/b.poses.IAIDO_HEIGHT)
 var height=dim.y
 var fade=1.-smoothstep(first-12.,first-6.,t)+smoothstep(last-10.,last-3.,t)
 if fade>0.:
  h.draw_texture_rect(tex,Rect2(home-Vector2(dim.x*.5,height),Vector2(dim.x*side,dim.y)),false,Color(1,1,1,fade))
  var hilt=home+Vector2(-10.*side,-height*.37)
  h.skin.glow(hilt.x,hilt.y,30.,Color(c,fade))
 var n=maxi(3,f.points.size())
 var prev=f.origin
 for j in n:
  var victim=f.points[j%f.points.size()]
  var mark=victim[0]
  var p=mark+Vector2(72.*side,[-7,14,-15][j%3])
  var age=t-first+2.-j*(last-first-11.)/maxi(1,n-1)
  if age>=-6. and age<14.:
   streak(h,prev,p,c,2.5,1.-smoothstep(-2.,6.,age))
   var region=Rect2(640,1355,307,250)
   if b.trial_sheet==null:b.trial_region({"id":5})
   for k in [2,1,0]:
    var at=p+Vector2(side*(k*21.-age*4.),0)
    var extent=region.size*(standing/b.poses.BLADE_HEIGHT)
    var box=Rect2(at-extent*Vector2(.5,.4375),extent*Vector2(side,1.))
    var tint=Color.WHITE if k==0 else c
    h.draw_texture_rect_region(b.trial_sheet,box,region,Color(tint,(1.-smoothstep(4.,14.,age))*(1.-k*.39)))
   if victim[1]:cut(h,mark,c,-.68 if j%2==0 else .65,age,92.)
   elif age>=0:cut(h,mark+Vector2(0,-56),c,-.25,age,53.)
  prev=p
 if t>=last-12. and t<last:streak(h,prev,f.origin,c,2.,sin(PI*(t-last+12.)/12.))
 if t>=last:
  for target in f.points:
   if target[1]:cut(h,target[0],c,-.16,t-last,145.)

func foreground(b,h,f):
 var t=b.elapsed*40.-f.start
 var c=Color(TONES[f.kind])
 if f.get("review",false):
  review.cast(b,h,f,t)
  return
 if f.actor.actor and f.id==35:return
 review.accents_all(b,h,f,t)
 if f.get("vehicle",false) or f.get("solo",false) or f.get("articulated",false):return
 contact_fx.accents(h,f,t)
 if f.actor.actor and f.id in [6,16,17,40,41,42]:return
 if f.actor.actor and f.id in [15,35]:
  var src=b.body_foot(f.actor)+Vector2(-43.,-b.body_height(f.actor)*(.92 if f.id==15 else .51))
  if f.id==15:src.y-=contact_fx.jade_height(f,t)
  for j in f.points.size():
   contact_fx.draw(h,f.id,src,f.points[j][0],f.hits,t,f.contacts,j)
  return
 if f.id in [325,330,333]:
  night.draw(self,h,f,t)
  return
 if f.get("iaido",false):
  iaido.draw(b,h,f,t)
  return
 if f.get("director",false) or f.get("pair",false):
  director.draw(b,h,f,t)
  return
 if f.phoenix:return
 if f.get("treasure",false):
  treasures.draw(b,h,f,t,true)
  return
 if f.get("volcano",false):
  volcano.field(b,h,f,t,true)
  return
 if f.get("eruption",false):
  eruption.field(h,f,t,true)
  return
 if f.get("xufu",false):
  xufu(b,h,f,t,true)
  return
 if f.id==3 and f.actor.actor and int(f.actor.id) in [1,3]:phoenix.curse_fire(b,h,f,t,true)
 if f.id==300:
  spirit_charge(b,h,f,t,true)
  return
 if f.id in CUSTOM_IMPACT:
  impact_scene(h,f,t)
  return
 if f.dash:
  swordsman(b,h,f,t,c)
  return
 for j in f.points.size():
  var p=f.points[j][0]
  if not f.points[j][1] and f.kind!="jade":continue
  for i in f.hits.size():
   var age=t-f.hits[i]
   if age<0 or age>=25:continue
   var fade=1.-age/25.
   if f.kind=="steel" or f.id==42:cut(h,p,c,-.72+i%3*.71,age,92.)
   if f.kind in ["water","void","earth"]:
    h.draw_arc(p,12.+age*3.1,0,TAU,48,Color(c,fade*.72),2.*fade,true)
   if f.kind in ["jade","wind"]:
    for n in 13:
     var spark=p+Vector2(38.*sin(n*2.4+age*.04),18.*cos(n*1.6)-age*(1.3+n%4))
     h.draw_circle(spark,1.9*fade,Color(c,fade))
    continue
   h.skin.glow(p.x,p.y,85.*fade,Color(c,fade))
   for k in (18 if f.hits.size()<4 else 8):
    var d=Vector2.from_angle(k*2.4+i*1.7+j)
    var q=p+d*age*(1.7+fposmod(k*1.23,3.))
    var color=Color.from_hsv(k*.2,.68,1.) if f.kind=="prism" else c
    if f.kind in ["fire","jade","venom"]:q.y-=age*2.9
    if f.kind in ["earth","water","frost"]:q.y+=age*(age*.22-3.)
    if f.kind=="sakura":
     q+=Vector2(12.*sin(age*.18+k),age*1.6)
     d=Vector2.from_angle(k+age*.16)
     h.draw_circle(q,2.5*fade,Color("fff0e6",fade))
    h.draw_line(q,q+d*(4.+8.*fade),Color(color,fade),3.*fade+.3,true)

# Sustained tell during the AT wait, separate from skill 300's release flash.
func chant(h,a,foot,height,time):
 var c=Color(AURA.get(a.img,"a4cbff"))
 if a.img=="b幽幽子.png":c=director.ROSE
 if c.v<.2:c=Color("b495ff")
 var pearl=c.lerp(Color.WHITE,.64)
 var radius=clampf(height*.56,38.,128.)
 var pulse=.5+.5*sin(time*3.)
 h.skin.glow(foot.x,foot.y-height*.42,radius*1.65,Color(c,.27+.13*pulse))
 for j in 2:
  var ring=PackedVector2Array()
  var r=radius*(1.+j*.13)
  for n in 65:ring.append(foot+Vector2.from_angle(TAU*n/64.)*Vector2(r,r*.25))
  h.draw_polyline(ring,Color(c,.22),4.,true)
  h.draw_polyline(ring,Color(pearl,.84-.29*j),1.15,true)
 for n in 22:
  var u=fposmod(n*.618034+time*(.42+.047*(n%4)),1.)
  var theta=n*2.4+time*1.75
  var point=foot+Vector2(cos(theta)*radius*(1.08-.24*u),sin(theta)*radius*.25-height*u*1.09)
  var alpha=sin(PI*u)
  h.skin.glow(point.x,point.y,8.,Color(c,alpha*.74))
  if a.img=="b幽幽子.png" and n%3==0:director.petal(h,point,theta,3.4,alpha)
  else:h.draw_circle(point,1.+.6*alpha,Color(pearl,alpha),true,-1,true)

func spirit_charge(b,h,f,t,front):
 var c=Color(AURA.get(f.actor.img,"a4cbff"))
 var first=f.hits[0]
 var u=clampf(t/maxf(first,1.),0.,1.)
 var foot=b.unit_anchor(f.actor)
 if b.state.foes.size()==1 and b.stage_layout()==null:foot.y=363
 var body=b.g.artwork(f.actor.img)
 var dim=body.get_size()*b.foe_scale(f.actor)
 var center=foot+Vector2(0,b.foe_height(f.actor)*.06-dim.y*.5)
 var r=maxf(dim.x,dim.y)*.75+15.
 for j in 3:
  var k=1.-smoothstep(.13+j*.08,.88+j*.06,u)
  var a=smoothstep(j*.055,.21+j*.055,u)*smoothstep(0.,.19,k)
  if a<=0.:continue
  var line=PackedVector2Array()
  var tilt=sin(t*.062+j*TAU/3.)*.42
  for i in 45:
   var theta=PI*i/44.+(0. if front else PI)
   line.append(center+Vector2(cos(theta),sin(theta)*.32).rotated(tilt)*r*k+Vector2(0,(j-1)*dim.y*.27*k))
  # Keep the queen's turquoise charge particles, without drawing the orbit.
  if c==Color("36ffdf"):
   for n in 6:
    var pos=center.lerp(line[int(fposmod(n/6.+t*.021,1.)*44)],.26+.7*fposmod(n*.618+j*.42+t*.019,1.))
    h.draw_circle(pos,2.2,Color(c,a*.88),true,-1,true)
  else:
   h.draw_polyline(line,Color(Color("bb9aff") if c.v<.2 else c,a*.28),7.,true)
   h.draw_polyline(line,Color(c,a*.95),2.5,true)
  var phase=fposmod(t*.045+j*.32,1.)
  if (phase<.5)==front:
   var spark=line[int(fposmod(phase*2.,1.)*44)]
   h.skin.glow(spark.x,spark.y,21.,Color(c,a))
   h.draw_circle(spark,2.205,Color(c.lerp(Color.WHITE,.68),a))
 var flash=smoothstep(first-2.,first+1.,t)*(1.-smoothstep(first+1.,first+9.,t))
 if front and flash>0.:
  h.skin.glow(center.x,center.y,r,Color(c,flash))
  h.draw_texture_rect(b.mask_for(body),Rect2(center-dim*.5,dim),false,Color(c.lerp(Color.WHITE,.76),flash*.78))

# The seal stays on the floor. Front and back motes share one projected orbit.
func wisp(foot,heart,j,k,a):
 var radius=(56.+12.*sin(j*1.7))*(1.-smoothstep(.36,1.,k))
 var lift=sin(PI*k)*(26.+6.*cos(j*1.31))
 return foot.lerp(heart,smoothstep(.16,1.,k))+Vector2.from_angle(a)*Vector2(radius,SEAL_DEPTH*radius)-Vector2(0,lift)

# Continue the double ring and eight stars of the casting marker.
const SEAL_DEPTH=.29
func draw_seal(h,foot,r,spin,alpha,water,flame,opening):
 var plane=Vector2(r,r*SEAL_DEPTH)
 var pearl=Color("bdacec").lerp(Color("fff1d2"),opening)
 h.draw_set_transform(foot,0.,Vector2(1.,SEAL_DEPTH))
 h.draw_circle(Vector2.ZERO,r,Color("211533",alpha*.22))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for side in 2:
  var base=spin+PI*side
  var tint=pearl.lerp(water if side==0 else flame,opening)
  for ratio in [1.,.80]:
   var rim=PackedVector2Array()
   var colors=PackedColorArray()
   for j in 49:
    var a=PI*j/48.
    rim.append(foot+Vector2.from_angle(base+a-.93)*plane*ratio)
    colors.append(Color(pearl.lerp(tint,sin(a)*.83),alpha*.88))
   h.draw_polyline_colors(rim,colors,1.25,true)
  var flow=alpha*opening
  # Each current curls inward behind its leading star, fading to a fine tip.
  for j in 48:
   var k=j/48.
   var a=base+1.72-k*2.42
   var q=foot+Vector2.from_angle(a)*plane*(.51+.23*k)
   var w=sin(PI*pow(k,.58))*(1.-k)
   h.draw_set_transform(q,0.,Vector2(1.,SEAL_DEPTH))
   h.draw_circle(Vector2.ZERO,r*(.04+.21*w),Color(tint,.11*flow*(1.-k)),true,-1,true)
   h.draw_circle(Vector2.ZERO,r*(.025+.109*w),Color(tint.lightened(.33),.26*flow*(1.-k)),true,-1,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  var core=foot+Vector2.from_angle(base+1.29)*plane*.55
  h.skin.glow(core.x,core.y,16.,Color(tint,flow))
  h.skin.star(core.x,core.y,4.3*flow,Color(pearl,flow))
  for j in 4:
   var q=foot+Vector2.from_angle(base-.93+j*PI/4.)*plane*.9
   h.skin.star(q.x,q.y,(4. if j==0 else 2.7)*alpha,Color(pearl,alpha))

func xufu(b,h,f,t,front):
 var rect=b.party_rect(b.state.team.find(f.actor))
 var foot=Vector2(rect.get_center().x,rect.end.y-5.)
 var heart=foot+Vector2(-.095,-.43)*rect.size.y
 var hit=float(f.hits[0])
 var u=clampf(t/hit,0.,1.)
 var fade=1.-smoothstep(hit,f.end-f.start,t)
 var opening=smoothstep(0.,.21,u)
 var circle=1.-smoothstep(.86,1.,u)
 var r=lerpf(46.,92.,opening)*(1.-smoothstep(.87,1.,u))
 var spin=t*.068+u*u*3.5
 var water=Color("489dff")
 var flame=Color("ff4834")
 var gold=Color("e2f7ff")
 if not front and r>0.:draw_seal(h,foot,r,spin,circle,water,flame,opening)
 if u<.18:return
 for j in 54:
  var birth=.18+j*.011
  var duration=minf(.22+.055*sin(j*2.4),1.-birth)
  var k=(u-birth)/duration
  if k<=0. or k>=1.:continue
  var source_angle=.64+PI*(j%2)+.87*sin(j*2.4)
  var a=source_angle+spin+k*1.55
  if (sin(a)>0.)!=front:continue
  var c=water if j%2==0 else flame
  var power=smoothstep(0.,.15,k)*(1.-smoothstep(.87,1.,k))
  var q=wisp(foot,heart,j,k,a)
  for n in range(1,9):
   var lag=n*.014
   if k<lag:break
   var old_u=u-lag*duration
   var old_a=source_angle+old_u*hit*.068+old_u*old_u*3.5+(k-lag)*1.55
   var tail=wisp(foot,heart,j,k-lag,old_a)
   h.draw_circle(tail,(4.-n*.34)*power,Color(c,.32*power*(1.-n/9.)),true,-1,true)
  h.skin.glow(q.x,q.y,20.,Color(c,power))
  h.draw_circle(q,3.8*power,Color(c,.75*power))
  h.draw_circle(q,2.*power,Color("fffde4",power))
  if j%4==0:h.skin.star(q.x,q.y,5.*power,Color(gold,power))
 if front:
  var charge=smoothstep(.34,1.,u)*fade
  h.skin.glow(heart.x,heart.y,48.,Color(water,charge*(.52+.4*sin(t*.18))))
  h.skin.glow(heart.x,heart.y,36.,Color(flame,charge*(.52-.4*sin(t*.18))))
  h.skin.star(heart.x,heart.y,charge*(6.+9.*smoothstep(.95,1.,u)),Color(gold,charge))

# Anchor effects to the displayed pose. State durations remain owned by combat.
const HANDS_LATE=[[Vector2(.49,.74)],[Vector2(.21,.5),Vector2(.43,.69)],[Vector2(.31,.58),Vector2(.48,.58)],[Vector2(.53,.76),Vector2(.25,.6)]]
const HANDS_EARLY=[[Vector2(.48,.71),Vector2(.21,.71)],[Vector2(.19,.51),Vector2(.4,.69)],[Vector2(.29,.59),Vector2(.48,.59)],[Vector2(.54,.74),Vector2(.24,.57)]]
func enhanced(h,a,box,pose,time,hands=[]):
 if pose<0 or pose>3 or a.hp<=0 or not a.has("xufu_states"):return
 if a.effects.has("17") and "17" in a.xufu_states:
  var foot=Vector2(box.get_center().x,box.end.y-2.)
  for j in 3:
   var points=PackedVector2Array()
   var colors=PackedColorArray()
   for k in 29:
    var u=k/28.
    var d=Vector2.from_angle(time*4.1+j*TAU/3.-u*2.6)
    var r=27.+9.*sin(time*2.+j)+12.*u
    points.append(foot+Vector2(d.x*r,d.y*r*.23-12.*(1.-u)))
    colors.append(Color("a5e8ff",.82*pow(sin(u*PI),.7)))
   h.draw_polyline_colors(points,colors,1.8,true)
   h.draw_circle(points[3],1.5,Color("ddfcff"))
 if a.effects.has("10") and "10" in a.xufu_states:
  var power=.86+.14*sin(time*5.)
  if hands.is_empty():hands=(HANDS_EARLY if int(a.id)==1 else HANDS_LATE)[pose]
  for anchor in hands:
   var palm=box.position+box.size*anchor
   h.skin.glow(palm.x,palm.y,19.*power,Color("ff2012"))
   h.draw_circle(palm,6.*power,Color("ff180d",.52),true,-1,true)
   h.draw_circle(palm,3.4*power,Color("ff682c",.64),true,-1,true)
   for j in 4:
    var k=fposmod(time*1.5+j*.25,1.)
    h.draw_circle(palm+Vector2(sin(j*4.+k*2.)*5.,-13.*k),1.65*(1.-k),Color("ff4925",1.-k))

func quake_camera(h,f,t):
 var age=t-f.hits[0]
 var force=smoothstep(-16.,-2.,age)*(1.-smoothstep(f.hits[-1]-f.hits[0],f.hits[-1]-f.hits[0]+14.,age))
 var shift=Vector2(17.*sin(age*.54),8.*cos(age*.97))*force
 var z=1.+.034*force
 h.draw_set_transform(Vector2(640,360)*(1.-z)+shift,0.,Vector2.ONE*z)

func stone(h,p,r,spin,mud,alpha):
 if r<.6:return
 var base=Color("b47b31" if mud else "796354",alpha)
 var pts=PackedVector2Array()
 for k in 7:
  pts.append(p+Vector2.from_angle(k*TAU/7.+spin)*r*[1.,.76,.95,.78,1.,.81,.91][k])
 var center=p+Vector2(-.17,-.21)*r
 for k in 7:
  var tone=.76-.34*sin(k*TAU/7.+spin+.45)
  var tint=base*Color(tone,tone,tone,1.)
  h.draw_polygon(PackedVector2Array([center,pts[k],pts[(k+1)%7]]),PackedColorArray([tint.lightened(.26),tint,tint]))
 pts.append(pts[0])
 h.draw_polyline(pts,Color("53351d",alpha),maxf(.5,r*.065),true)

func falling_rocks(h,p,age,i,j):
 if age< -24. or age>=16.:return
 var offset=Vector2([0.,-24.,26.][i%3],10.)
 var u=clampf(1.+age/24.,0.,1.)
 if age<0.:
  for k in 6:
   var q=p+offset+Vector2((1.-u)*(j-1)*65.,-480.*(1.-u*u))
   if k>0:q+=Vector2(41.*sin(k*4.+i),-k*13.)
   stone(h,q,[30.,8.,11.,6.,9.,5.][k],u*3.+k+i,(i+k)%2==1,1.)
 else:
  var fade=1.-age/16.
  for k in 11:
   var q=p+offset+Vector2((k-5)*age*1.38,age*(age*.65-5.-k%4*2.))
   stone(h,q,(5.+k%5)*fade,k+age*.32,k%2==0,fade)
   h.draw_circle(p+offset+Vector2((k-5)*(3.+age),24.-age*(k%3)),9.+age,Color(.83,.62,.36,.18*fade),true,-1,true)

func water_burst(h,p,age,mud,i):
 var c=Color("ecb84c" if mud else "56caff")
 var r=32. if mud else 72.
 var u=smoothstep(-26. if mud else -40.,0.,age)
 if age<0.:
  if u<.01:return
  var radius=r*(.13+.87*u)
  var center=p+Vector2(0,32.*(1.-u))
  h.draw_circle(center,radius,Color(c,.26*u),true,-1,true)
  for k in 6:
   h.draw_arc(center,radius*(1.-k*.045),0.,TAU,64,Color(c,(.61-k*.09)*u),radius*.055,true)
  if mud:
   for k in 12:
    var at=center+Vector2.from_angle(k*2.4+u*2.)*radius*(.25+.12*(k%5))
    stone(h,at,radius*(.11+.045*(k%4)),k+u,true,u)
  h.draw_arc(center,radius*.84,3.55,4.51,20,Color(1.,1.,.96,.88*u),radius*.085,true)
  h.draw_arc(center,radius*.92,.37,1.27,20,Color(.98,1.,1.,.76*u),radius*.034,true)
  h.draw_circle(center+Vector2(-.61,-.26)*radius,radius*.076,Color(1.,1.,1.,u))
 elif age<18.:
  var fade=1.-age/18.
  h.skin.glow(p.x,p.y,r*1.65,Color(c,fade))
  for k in (14 if mud else 36):
   var d=Vector2.from_angle(k*2.4+i)
   var head=p+d*(r*(.5+k%5*.12)+age*(3.+k%7))+Vector2(0,age*(age*.44-5.))
   if mud and k%2==0:stone(h,head,(4.+k%7)*fade,k+age*.2,true,fade)
   else:
    h.draw_line(head-d*fade*(8.+k%4*5.),head,Color(c,fade),4.*fade,true)
    h.draw_circle(head,fade*(2.+k%4),Color(c.lightened(.6),fade),true,-1,true)

func impact_scene(h,f,t):
 var violet=f.id in [312,313] and int(f.actor.id)==11
 for j in f.points.size():
  var p=f.points[j][0]
  for i in f.hits.size():
   var age=t-f.hits[i]
   if age>=0. and j not in f.contacts[i] and f.id not in [321,322]:
    if f.id in [312,313]:iaido.slash(h,p-Vector2(0,56),-.42,Color("a760ff" if violet else "508bff"),age,70.,16.,0.,false,true)
    continue
   match f.id:
    307,323:
     if i==0 or age>=0.:water_burst(h,p,age,f.id==307,i)
    327:falling_rocks(h,p,age,i,j)
    312,313,326:
     if age>=0. and age<11.:
      if f.id==313:
       iaido.slash(h,p,-.36,Color("d8a3ff" if violet else "8ebfff"),age+.7,157.,-34.,1.,false,true)
       director.burst(h,p,Color("bb73ff" if violet else "83baff"),90.,1.-age/11.)
       continue
      var tint=Color("45f0db" if f.id==326 else "ae59ff" if violet else "3986ff")
      iaido.slash(h,p,[-.51,.49,-.25,.35,-.13][i],tint,age+.5,96. if i<4 else 133.,23. if i%2==0 else -26.,0.,false,true)
      h.skin.glow(p.x,p.y,69.,Color(tint,1.-age/11.))
    321,322:
     var glow=smoothstep(-39.,-3.,age)*(1.-smoothstep(0.,15.,age))
     h.skin.glow(p.x,p.y,110.,Color(.18,1.,.33,glow))
     for k in 21:
      var u=fposmod(k*.618+age*.023,1.)
      var q=p+Vector2(49.*sin(k*2.4+u),58.-u*134.)
      var a=glow*sin(PI*u)
      h.draw_circle(q,4.*a,Color(.46,1.,.56,a),true,-1,true)
      h.draw_circle(q,1.8*a,Color(.94,1.,.85,a),true,-1,true)

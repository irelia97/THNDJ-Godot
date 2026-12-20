extends RefCounted
# Pose changes follow the original impact clock. Distances are in battle canvas pixels.
# Windup, anticipation, impacts, follow-through, travel, lift. Negative travel closes to melee.
const FIRE={
 1:[4,6,[3,30],7,151,89],3:[36,16,[33],35,27,0],
 4:[0,0,[0],0,0,0],5:[0,24,[31],7,0,0],
 6:[4,37,[5,34,38,28],7,49,24],7:[0,0,[0],0,0,0],
 8:[0,0,[0],0,0,0],9:[7,4,[36],16,0,0],
 10:[36,4,[6],16,8,20],11:[7,4,[6,36,6],7,22,108],
 12:[16,36,[2,33,34,18,5,3],7,56,43],13:[4,16,[6],36,0,36],
 35:[4,8,[3],7,-64,17],48:[4,6,[3,30,5],7,158,83]
}
# Branch held close, lifted, directed, opened. Early costume stays on its own sheet.
const MOON={
 15:[0,1,[2,3],1,18,19],16:[0,1,[3,2],1,20,36],17:[0,1,[3,2],1,20,36],
 22:[3,2,[0],0,0,0],23:[0,1,[2,3,2],1,27,14],25:[0,1,[3],0,0,0],
 27:[3,1,[0],3,0,12],29:[0,1,[3],1,12,26],31:[0,3,[1,2,3],1,17,46],
 33:[0,2,[1],3,11,34],48:[0,1,[3,2],1,35,47]
}
const BLADE={
 37:[0,0,[2,3,2,3],0,-75,0],39:[0,1,[3,2,1,3,2,3,1,2],0,-83,21],
 40:[0,0,[1],0,0,0],41:[0,0,[2],0,33,0],42:[0,1,[3,2],0,0,0]
}
# Director: hand on hilt, overhead, thrust, sword at rest. No unarmed spell frames.
const DIRECTOR={
 314:[0,1,[2,1],0,-78,0],
 315:[3,0,[2,1,2],0,-72,14],316:[0,1,[2,0,1],3,52,24],
 317:[3,1,[1],0,0,0],318:[0,1,[2,0,2,1],3,80,0],
 319:[3,0,[1,2,0],3,32,18]
}
# Approach, arc and rhythm. Bodies use each creature's own windup/attack/recovery drawings.
const FOES={
 301:[19,9],302:[41,21],303:[-44,54],304:[20,8],305:[32,32],
 306:[13,12],307:[26,17],308:[0,34],312:[-62,19],313:[-61,41],
 320:[47,40],321:[0,48],322:[75,55],323:[39,11],324:[9,28],325:[25,39],
 326:[-70,30],327:[16,65],328:[65,47],329:[-74,25],330:[34,9],331:[15,43],
 332:[0,56],333:[33,67],390:[-50,27],392:[24,0],393:[31,15],
 430:[-77,6],431:[24,12],432:[15,31],433:[-99,80],616:[29,49],617:[11,31]
}
var frames=[]
func sheet_pose(row,col):
 if frames.is_empty():
  var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/spell_poses.png")
  for box in [Rect2i(55,60,271,286),Rect2i(390,10,280,336),Rect2i(710,84,355,262),Rect2i(1095,26,346,320),
              Rect2i(96,391,243,309),Rect2i(412,369,248,331),Rect2i(663,403,405,297),Rect2i(1095,406,330,294)]:
   var tile=sheet.get_region(box)
   tile.fix_alpha_edges()
   tile.generate_mipmaps()
   frames.append(ImageTexture.create_from_image(tile))
 return frames[row*4+col]

func score(b,a,id):
 if a.actor:
  match int(a.id):
   1,3:return FIRE.get(id)
   2,4:return MOON.get(id)
   5:return BLADE.get(id)
 elif id==302 and b.opponents.handles(a):return [0,1,[2],3,0,0]
 elif a.img=="b幽幽子.png":return DIRECTOR.get(id)
 elif a.img=="b妖梦.png":
  return BLADE.get(id-272)
 elif FOES.has(id) and b.poses.atlas.enemies.has(a.img):
  var path=FOES[id]
  return [0,1,[2,3] if id in [312,326,329,328,330,331,332,333] else [2],3,path[0],path[1]]
 return null

func bind(b,first,f):
 if f==null:return
 var plan=score(b,f.actor,f.id)
 if plan==null:return
 f.cast_list=[[f.actor,plan]]
 if f.id==48:
  for a in b.state.team.slice(0,2):
   if not is_same(a,f.actor) and score(b,a,48)!=null:f.cast_list.append([a,score(b,a,48)])
 for j in range(first,b.tracks.size()):
  # These two sheets launch multiple flying swords, separate from the caster.
  if b.tracks[j].id not in ["190","191"]:b.tracks[j].performed=true

func performing(f,a):
 if f==null:return false
 if f.get("vehicle",false) or f.get("articulated",false) or f.get("review",false) or f.get("solo",false):return is_same(f.actor,a)
 if f.dash:return is_same(f.actor,a)
 for entry in f.get("cast_list",[]):
  if is_same(entry[0],a):return true
 return false

func sprite(b,a,n,height):
 if a.actor:
  match int(a.id):
   4:return b.drawings.frame(4,b.drawings.MOON[n],height)
   5:return b.drawings.frame(5,b.drawings.BLADE[n],height)
 elif b.opponents.handles(a):return b.opponents.sample(a,b.opponents.ATTACK[int(a.id)][n],height)
 elif a.img=="b妖梦.png":return b.drawings.frame(5,b.drawings.BLADE[n],height,true)
 elif a.img=="b幽幽子.png":return b.lights.director.sample(b.lights.director.ATTACK[n],height)
 var pivot=.5
 var tex
 var flip=false
 var scale_factor
 if a.actor and int(a.id) in [1,3]:
  tex=b.poses.pose(b.poses.SHEETS[int(n/8)],n%8+(8 if int(a.id)==3 else 0))
  flip=n in [13,14,15,24,25,26,27,29,30,31]
  scale_factor=height/b.poses.MOKOU_HEIGHT
 elif a.actor and int(a.id)==2:
  var region=b.trial_region(a,[2,1,4,1][n])
  return [b.costume_sheet(a),region.size*height/b.trial_region(a).size.y,pivot,false,region]
 elif a.actor or a.img=="b妖梦.png":
  var blade=not a.actor or int(a.id)==5
  tex=sheet_pose(1 if blade else 0,n)
  pivot=[.5,.51,.68,.63][n] if blade else [.55,.55,.59,.55][n]
  flip=not a.actor
  if flip:pivot=1.-pivot
  scale_factor=height/(b.poses.BLADE_HEIGHT if blade else b.poses.MOON_HEIGHT)
 else:
  tex=b.poses.enemy(a.img,n)
  if int(a.id)==8 and a.img=="b史莱姆.png":tex=b.g.hue_variant(tex,240)
  scale_factor=b.foe_scale(a)
 return [tex,tex.get_size()*scale_factor,pivot,flip,Rect2()]

func paint(h,s,p,tint):
 var size=s[1]
 var rect=Rect2(p-Vector2(size.x*s[2],size.y),size)
 if s[3]:rect.size.x*=-1.
 if s[4].has_area():h.draw_texture_rect_region(s[0],rect,s[4],tint)
 else:h.draw_texture_rect(s[0],rect,false,tint)

func draw(b,h,f):
 if f.get("vehicle",false):
  b.lights.review.vehicle(b,h,f,b.elapsed*40.-f.start)
  return
 if f.get("articulated",false):
  b.lights.review.choreo.draw(b,h,f,b.elapsed*40.-f.start,b.lights.review)
  return
 if f.get("solo",false):
  b.lights.review.cast_party(b,h,f,b.elapsed*40.-f.start)
  return
 if f.get("review",false):return
 if f.get("iaido",false) or f.get("director",false):return
 for entry in f.get("cast_list",[]):perform(b,h,f,entry[0],entry[1])

# Moonlight strikes independently of the caster. Keep a single silhouette through every hit.
func moon_cast(f,t):
 var first=float(f.hits[0])
 var length=f.end-f.start
 var release=minf(f.hits[-1]+5.,length-5.)
 var land=smoothstep(release,minf(length,release+18.),t)
 var rise=smoothstep(0.,maxf(1.,first*.86),t)
 var pose=0 if t<first*.3 else 1 if rise<1. or land>0. else 3
 return [pose,Vector2(-20.,-36.)*rise*(1.-land)]

func perform(b,h,f,a,plan):
 var home=b.body_foot(a)
 var height=b.body_height(a) if a.actor or a.img=="b妖梦.png" else b.foe_height(a)
 if f.get("treasure",false):
  b.lights.treasures.perform(b,h,f,home,height)
  return
 if f.get("volcano",false):
  var time=b.elapsed*40.-f.start
  b.lights.phoenix.curse_pose(b,h,a,home,height,time,f.hits[0],true)
  return
 if f.get("eruption",false):
  b.lights.eruption.perform(b,h,f,home,height)
  return
 if f.get("xufu",false) or (f.id==7 and a.actor and int(a.id) in [1,3]):
  # Use the actual casting stance, including the exact pre-cast scale and foot pivot.
  var region=b.gesture(a,1)
  var size=region.size*(height/b.pose_reference(a,true))
  var box=Rect2(home-Vector2(size.x*.5,height),size)
  h.draw_texture_rect_region(b.gesture_sheet,box,region)
  if b.elapsed*40.-f.start>=f.hits[0]:b.lights.enhanced(h,a,box,1,b.g.clock)
  return
 if f.phoenix:
  b.lights.phoenix.draw(b,h,f,home,height)
  return
 var side=-1. if a.actor else 1.
 var t=b.elapsed*40.-f.start
 var length=f.end-f.start
 var first=float(f.hits[0])
 var last=float(f.hits[-1])
 if a.actor and f.id==35:
  b.lights.review.kindle(b,h,f,t,home,height)
  return
 if f.id==302 and b.opponents.handles(a):
  # The original overhead chests appear at release, before the two contacts.
  var pose=0 if t<4. else 1 if t<11. else 2 if t<19. else 3 if t<23. else 4 if t<30. else 5 if t<38. else 0
  b.opponents.draw(h,a,pose,home,height)
  return
 if a.actor and f.id==42:
  var phase=b.lights.contact_fx.satellite_pose(f.hits,t)
  h.draw_set_transform(home,0.,Vector2(1.,.23))
  h.draw_circle(Vector2.ZERO,height*.3,Color(.07,.04,.11,.39),true,-1,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  if phase<0:b.drawings.sheathe(h,home,height,false,false,clampf((t-last)/14.,0.,1.))
  else:b.drawings.draw(h,5,phase,home,height)
  return
 if a.actor and f.id==41:
  # The counter is drawn separately, only when state 169 actually triggers.
  var rig=b.lights.review.path_rig
  var focus=rig.sample(5,[[0,0],[32,1,23],[72,2,27],[125,1,30],[152,3,21],[170,0,15]],t)
  rig.draw(b,h,5,focus,home,height)
  return
 if a.actor and f.id in [16,17]:
  var cast=moon_cast(f,t)
  h.draw_set_transform(home+Vector2(cast[1].x,0),0.,Vector2(1.,.23))
  h.draw_circle(Vector2.ZERO,height*.3,Color(.07,.04,.11,.39),true,-1,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  var drift=smoothstep(0.,28.,t)*(1.-smoothstep(last,last+12.,t))
  var point=home+cast[1]+Vector2(-7.*sin(t*.058),-5.*sin(t*.114))*drift
  var pose=cast[0]
  if int(a.id)==4:
   var rig=b.lights.review.path_rig
   var arc_pose=rig.sample(4,[[0,0],[first*.27,4,13],[first*.51,7,15],[first-15.,1,14],[first-4.,3,11],[length-1.,0,11]],t)
   rig.draw(b,h,4,arc_pose,point,height)
  else:paint(h,sprite(b,a,pose,height),point,Color.WHITE)
  return
 if a.actor and f.id==15:
  var floating=home-Vector2(0.,b.lights.contact_fx.jade_height(f,t))
  if int(a.id)==4:
   var rig=b.lights.review.path_rig
   rig.draw(b,h,4,rig.sample(4,[[0,0],[12,2,10],[first-4.,1,14],[length-.1,0,7]],t),floating,height)
  else:paint(h,sprite(b,a,1,height),floating,Color.WHITE)
  return
 var goal=home+Vector2(side*plan[4],0)
 var close=plan[4]<0
 if close:goal=f.points[0][0]+Vector2(side*plan[4],height*.4)
 var wind=maxf(0.,first-(15. if close else 10.))
 var rush=smoothstep(wind,maxf(wind+1.,first),t)
 if f.id in [331,332,333]:
  b.lights.night.caster(b,h,f,t,home)
  return
 if f.id==313:rush=smoothstep(first-10.,first+2.,t)
 if f.id in [312,326]:rush=smoothstep(first-21.,first-8.,t)
 var recovery=minf(last+5.,length-5.)
 var back=smoothstep(recovery,minf(length,recovery+18.),t)
 var move=rush*(1.-back)
 var index=0
 var age=t-first
 for i in f.hits.size():
  if t>=f.hits[i]:
   index=i
   age=t-f.hits[i]
 var next=f.hits[index+1]-t if index+1<f.hits.size() else INF
 var n=plan[0]
 if t>=minf(first*.47,wind):n=plan[1]
 if age>=-1.:
  n=plan[2][index%plan[2].size()]
  if age>6. and next>5.:n=plan[3]
  if age>6. and next<=5.:n=plan[1]
 var thrust=0.
 if f.id==312 and t<first-8.:n=0
 if f.id==313:
  n=1 if t<first-2. else 2
 if f.id in [312,326] and t>=first-8.:
  var strike=mini(index+int(next<=2.),f.hits.size()-1)
  var dt=t-f.hits[strike]
  n=1 if dt< -2. else (2 if dt<0. else 3)
  if f.id==312:n=1 if dt< -1. else (2 if dt<1.5 else 3)
  thrust=side*13.*(smoothstep(-3.,0.,dt)-smoothstep(0.,3.,dt))
 if t>=recovery:n=plan[3]
 var punch=a.actor and int(a.id) in [1,3]
 var katana=(a.actor and int(a.id)==5) or (not a.actor and a.img in ["b幽幽子.png","b妖梦.png","b剑道馆弟子1.png","b拟态门徒.png","b魔剑.png"])
 if punch and f.id==35 and t<first-2.:
  n=[4,16,17,18,37,8][clampi(int(t/maxf(1.,first)*6.),0,5)]
 if t>=recovery+17.:
  if punch:n=0
  elif not a.actor and a.img not in ["b妖梦.png","b幽幽子.png"]:n=0
 if f.id==317 and t<first-1.:
  n=3 if t<12. else 0 if t<34. else 1
 var charge=smoothstep(0.,maxf(1.,wind),t)*(1.-rush)
 var pos=home.lerp(goal,move)+Vector2(thrust,0.)-Vector2(side*charge*(13. if close else 6.),0)
 if f.id==317:
  pos.x+=108.*smoothstep(12.,42.,t)*(1.-smoothstep(first-19.,first+3.,t))
 var arc=sin(PI*rush) if close or f.id==327 else smoothstep(0.,maxf(1.,first*.86),t)*(1.-back)
 if age>=0. and t<recovery:
  var beat=sin(PI*clampf(age/6.,0.,1.))
  pos.x+=side*beat*(10. if katana or punch else -5.)
  if plan[5]>0 and not close and f.id!=327:arc+=.09*sin(age*.32)*beat
 if back>0. and close:arc+=.35*sin(PI*back)
 if f.id==313:
  arc*=.09
  if t>=first-10.:pos.y+=24.*b.foe_scale(a)*(1.-rush)
 if f.id==312:arc*=.34
 var c=Color(b.lights.TONES[f.kind])
 if punch and f.id==3:pos=home
 h.draw_set_transform(pos,0.,Vector2(1.,.23))
 h.draw_circle(Vector2.ZERO,clampf(height*.3,12.,42.),Color(.07,.04,.11,.39),true,-1,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 pos.y-=arc*plan[5]
 if punch and f.id==3:
  b.lights.phoenix.curse_pose(b,h,a,home,height,t,first)
  return
 if a.actor and int(a.id)==4 and f.id in [22,27,29,31,33,48]:
  var route={
   22:[[0,0],[12,2,9],[29,1,13],[35,3,6],[44,0,9]],
   27:[[0,0],[24,4,15],[54,7,21],[83,1,18],[92,3,9],[102,0,10]],
   29:[[0,0],[35,2,22],[73,1,25],[99,3,17],[113,0,13]],
   31:[[0,0],[14,4,11],[30,1,14],[40,3,10],[62,7,15],[80,3,14],[101,1,16],[119,3,12],[134,0,14]],
   33:[[0,0],[32,4,19],[69,2,24],[105,7,22],[128,1,16],[139,0,11]],
   48:[[0,0],[24,2,18],[61,7,25],[94,1,22],[118,3,16],[133,2,12],[142,3,8],[155,0,13]]}
  var rig=b.lights.review.path_rig
  rig.draw(b,h,4,rig.sample(4,route[f.id],t),pos,height)
  return
 var s=sprite(b,a,n,height)
 if a.actor and int(a.id)==4:
  if t>=recovery:s=b.drawings.frame(4,b.drawings.SETTLE,height)
  elif t>=first-6. and t<first:s=b.drawings.frame(4,b.drawings.RELEASE,height)
  elif t>=wind-6. and t<first-6.:s=b.drawings.frame(4,b.drawings.LOAD_POSE,height)
 if a.actor and int(a.id)==3 and f.id in [6,10,11,12,13,35,48]:
  # Keep the long ground combo on the original atlas. Supplement only the
  # airborne and dedicated finish poses, timed to their contact windows.
  if t>=recovery and t<recovery+6.:s=b.drawings.frame(3,11,height)
  elif f.id==11 and t>=first-7. and t<recovery:
   s=b.drawings.Q.spell(9 if t<first-1. else 10 if index==1 else 11,height,false)
  elif age>=-1. and age<5.:
   if f.id==6 and index==3:s=b.drawings.Q.spell(13,height,false)
   elif f.id==12 and index==4:s=b.drawings.Q.spell(8,height,false)
   elif f.id==48 and index==1:s=b.drawings.Q.spell(10,height,false)
   elif f.id==35:s=b.drawings.Q.spell(12,height,false)
  if f.id==48 and t>=first-54. and t<recovery:s=b.drawings.Q.spell(12,height,false)
 if f.id in [312,313] and b.opponents.handles(a):
  var pose=1
  if f.id==312:
   if t<first-8.:pose=6 if int(a.id)==11 and t<wind else 1
   elif t>=recovery:pose=6
   elif int(a.id)==11:pose=[9,4,3][n-1]
   else:pose=[2,3,4][n-1]
  else:
   if t>=recovery:pose=6
   elif t>=first:pose=4
   elif t>=first-6.:pose=5
   elif t>=first-10.:pose=2
  if t<5.:pose=b.opponents.LOAD_POSE
  elif t>=recovery and t<recovery+5.:pose=b.opponents.FINISH
  s=b.opponents.sample(a,pose,height)
 if f.id==330 and b.opponents.handles(a):
  var pose=0 if t>=recovery else 1 if t<first-4. else 3 if index%2==0 else 2
  if t<6.:pose=b.opponents.LOAD_POSE
  elif t>=recovery and t<recovery+6.:pose=b.opponents.FINISH
  h.skin.glow(pos.x,pos.y-height*.65,height*.82,Color(.61,.47,1.,.4*(1.-back)))
  s=b.opponents.sample(a,pose,height)
 var spring=0.
 if f.id in [312,313,326]:
  var phase=back if back>0. else rush
  spring=sin(PI*phase)
  pos.y-=height*(.085 if back>0. else .055)*spring
  spring*=(-1. if back>0. else 1.)
 if close and move>.02 and move<.98:
  for j in [3,2,1]:
   paint(h,s,pos+(home-goal).normalized()*j*(21. if back==0 else -16.),Color(c,.32-j*.07))
 var lean=b.lights.review.breath(f,t)
 var turn=side*(.064*lean.z-.035*lean.y)*lean.x*f.get('force',1.)
 if f.id in [312,313,326]:turn=turn*.36-side*.14*spring
 h.draw_set_transform(pos,turn,Vector2.ONE)
 paint(h,s,Vector2.ZERO,Color.WHITE)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if not a.actor and a.img=="b幽幽子.png" and n==1:
  var tip=pos+Vector2(37,-height*.94)
  var power=.5+.35*sin(t*.21)
  h.skin.glow(tip.x,tip.y,31.+8.*power,Color("ff9abf",power))
  if f.id==317:
   for j in 22:
    var u=fposmod(t*.023+j*.618,1.)
    var d=Vector2.from_angle(j*2.4+t*.057)
    var p=tip+d*(1.-u)*101.
    h.draw_line(p,p+d.rotated(.55)*8.,Color("ffd7ed",sin(u*PI)),2.3,true)
 if f.id==317 and age>=0.:
  var center=pos-Vector2(0,height*.57)
  for j in 24:
   var d=Vector2.from_angle(j*TAU/24.+age*.064)
   var q=center+d*(21.+age*(6.+j%4))
   h.draw_line(q,q+d.rotated(.64)*10.,Color("ffcee7",1.-clampf(age/12.,0.,1.)),3.6,true)
 elif f.kind=="sakura":
  for point in f.points:
   if point[1]:b.lights.cut(h,point[0],c,-.58 if index%2==0 else .62,age,115. if f.id==317 else 69.)
 if katana and f.id not in [41,42] and age>=0. and age<9. and f.id not in [40,300,312,313,317,326]:
  var center=pos-Vector2(0,height*.48)
  var sweep=lerpf(-1.6,1.25,smoothstep(0.,5.,age))
  for j in 12:
   var angle=(sweep-j*.115)*(1. if index%2==0 else -1.)
   var radius=Vector2(side,1.)*height*.77
   var head=center+Vector2.from_angle(angle)*radius
   var tail=center+Vector2.from_angle(angle-(.115 if index%2==0 else -.115))*radius
   var weight=(1.-age/9.)*(1.-j/12.)
   b.lights.streak(h,head,tail,c,3.*weight+.3,weight)
   h.draw_line(head,tail,Color(Color.WHITE,weight),1.4,true)


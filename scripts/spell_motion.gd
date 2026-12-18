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
 15:[0,1,[2,3],1,18,19],16:[0,3,[1],3,0,23],17:[0,1,[3,2],1,20,36],
 22:[3,2,[0],0,0,0],23:[0,1,[2,3,2],1,27,14],25:[0,1,[3],0,0,0],
 27:[3,1,[0],3,0,12],29:[0,1,[3],1,12,26],31:[0,3,[1,2,3],1,17,46],
 33:[0,2,[1],3,11,34],48:[0,1,[3,2],1,35,47]
}
const BLADE={
 37:[0,0,[2,3,2,3],0,-75,0],39:[0,1,[3,2,1,3,2,3,1,2],0,-83,21],
 40:[0,0,[1],0,0,0],41:[0,0,[2],0,33,0],42:[0,1,[3,2,1],0,92,58]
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
  var sheet=Image.load_from_file("res://art/battle/spell_poses.png")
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
 if f.dash:return is_same(f.actor,a)
 for entry in f.get("cast_list",[]):
  if is_same(entry[0],a):return true
 return false

func sprite(b,a,n,height):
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
  if a.img=="b幽幽子.png" and n==2:pivot=.31
 return [tex,tex.get_size()*scale_factor,pivot,flip,Rect2()]

func paint(h,s,p,tint):
 var size=s[1]
 var rect=Rect2(p-Vector2(size.x*s[2],size.y),size)
 if s[3]:rect.size.x*=-1.
 if s[4].has_area():h.draw_texture_rect_region(s[0],rect,s[4],tint)
 else:h.draw_texture_rect(s[0],rect,false,tint)

func draw(b,h,f):
 if f.get("iaido",false) or f.get("director",false):return
 for entry in f.get("cast_list",[]):perform(b,h,f,entry[0],entry[1])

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
 var s=sprite(b,a,n,height)
 if f.id in [312,313] and n==2:s[2]=.32
 if close and move>.02 and move<.98:
  for j in [3,2,1]:
   paint(h,s,pos+(home-goal).normalized()*j*(21. if back==0 else -16.),Color(c,.32-j*.07))
 if f.id==313 and t<first-10.:
  var sink=smoothstep(0.,first-15.,t)
  var tex=s[0]
  var foot=tex.get_height()-50.
  var drop=24.*sink
  h.draw_set_transform(pos,0.,Vector2.ONE*b.foe_scale(a))
  h.draw_texture_rect_region(tex,Rect2(-tex.get_width()*.5,-tex.get_height()+drop,tex.get_width(),foot),Rect2(0,0,tex.get_width(),foot))
  h.draw_texture_rect_region(tex,Rect2(-tex.get_width()*.5,-50.+drop,tex.get_width(),50.-drop),Rect2(0,foot,tex.get_width(),50.))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 else:paint(h,s,pos,Color.WHITE)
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
 if katana and age>=0. and age<9. and f.id not in [40,300,312,313,317,326]:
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

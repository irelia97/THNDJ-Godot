extends RefCounted
const Q=preload("res://scripts/q_sprites.gd")
const LOAD_POSE=9
const FINISH=10
const RECOIL=11
const COWER=12
const HOOD_SEAL=12
# Source sheet, isolated cell, reference height and weight-bearing foot.
const CELLS={
 2:[
 ["foe3",85,20,125,272,272,.5],["qdojo",1014,0,165,306,300,.52],
 ["qdojo",376,0,190,306,300,.52],["qdojo",646,16,278,290,300,.43],
 ["qfoehit",680,40,227,259,304,.5],["foe3",353,31,179,258,272,.5],
 ["qdojo",1014,0,165,306,300,.52],["qfoehit",680,40,227,259,304,.5],
 ["qfoehit",318,58,310,197,269,.5],["qfoehit",991,43,211,253,300,.5],
 ["qdojo",1014,0,165,306,300,.52],["qfoehit",991,43,211,253,300,.5],
 ["qdojo",60,55,220,251,304,.5]],
 10:[
 ["foe3",61,957,156,274,274,.5],["foe3",352,962,184,267,274,.5],
 ["qdojo",348,315,232,305,300,.51],["foe3",643,976,315,253,274,.43],
 ["qdojo",963,322,281,298,300,.43],["qdojo",606,328,355,292,300,.39],
 ["foe3",1006,958,207,274,274,.42],["qfoehit",666,343,253,270,300,.5],
 ["qfoehit",302,366,330,208,285,.5],["qdojo",57,315,201,305,300,.55],
 ["foe3",352,962,184,267,274,.5],["qfoehit",990,321,216,294,300,.5]],
 11:[
 ["qdojo",57,632,200,302,290,.55],["qenemy",11,653,287,276,300,.46],
 ["qenemy",327,648,267,281,300,.46],["qenemy",917,649,328,280,300,.41],
 ["qenemy",890,950,360,291,300,.41],["qenemy",685,621,195,320,300,.37],
 ["qenemy",23,950,254,291,300,.5],["qenemy",630,973,244,268,300,.5],
 ["qenemy",281,1008,347,192,300,.5],["qdojo",343,625,237,309,300,.5],
 ["qdojo",952,633,282,301,300,.41],["qfoehit",15,631,296,300,305,.51]],
 22:[
 ["foe4",67,35,171,270,270,.5],["foe4",332,58,239,247,270,.58],
 ["qenemy",44,6,219,301,290,.53],["foe4",636,77,308,228,270,.46],
 ["qenemy",650,4,279,304,290,.5],["qenemy",947,8,286,300,290,.53],
 ["qenemy",974,319,197,302,290,.56],["qenemy",655,325,245,296,290,.5],
 ["qenemy",309,393,320,180,279,.5],["foe4",1000,37,196,268,270,.5],
 ["qenemy",974,319,197,302,290,.56],["qenemy",10,325,291,296,290,.55],["hood_seal",125,6,766,1356,1350,.55]]}
const ATTACK={2:[0,5,3,1],10:[0,2,3,4],11:[6,2,4,3],22:[0,1,3,9]}

func handles(a):
 return not a.actor and ((a.img=="b香霖子.png" and int(a.id)==2) or (a.img=="b剑道馆弟子1.png" and int(a.id) in [10,11]) or (a.img=="b黑衣人1.png" and int(a.id)==22))

func tile(id,index):
 var c=CELLS[id][index]
 return Q.tile(c[0],Rect2i(c[1],c[2],c[3],c[4]))

func sample(a,index,height,mirror=false):
 var id=int(a.id)
 var c=CELLS[id][index]
 return Q.sample(tile(id,index),float(height)/c[5],c[6],mirror)

func draw(h,a,index,foot,height,mirror=false,breath=0.,opacity=1.):
 var s=sample(a,index,height,mirror)
 var size=s[1]*Vector2(1.,1.-.015*breath)
 var box=Rect2(foot-size*Vector2(s[2],1.),size)
 if mirror:box.size.x*=-1.
 h.draw_texture_rect(s[0],box,false,Color(1,1,1,opacity))
 return box

func guard_index(b,a,hurt,slot_id):
 var id=int(a.id)
 var index=COWER if id==2 else (6 if id==11 else 0)
 if b.foe_cast(slot_id):index=HOOD_SEAL if id==22 else 1
 if id==22:
  var active=b.lights.current(b)
  if active!=null and active.id==300 and is_same(active.actor,a):index=6
 for action in b.stationary:
  if is_same(action[0],a):
   var age=b.elapsed*40.-action[1]
   if age>=-6. and age<11.:index=ATTACK[id][1 if age< -1. else 2 if age<5. else 3]
   if age>=-9. and age< -6.:index=LOAD_POSE
   if age>=8. and age<12.:index=FINISH
 if hurt:index=RECOIL if b.shown_hp(slot_id)>0 and b.hit_age(slot_id)<{2:8.,10:5.,11:7.,22:4.}[id] else 7
 return index

func guard(b,h,a,p,height,hurt,tint,slot_id):
 var id=int(a.id)
 var index=guard_index(b,a,hurt,slot_id)
 var phase=b.g.idle_seconds*TAU/{2:2.45,10:2.2,11:1.65,22:3.5}[id]+id
 var opacity=b.foe_alpha(slot_id)
 tint.a*=opacity
 var box=draw(h,a,index,p,height,false,.5+.5*sin(phase) if index in [0,6] or (id==2 and index==COWER) else 0.,opacity)
 if tint.a>0.:h.draw_texture_rect(b.mask_for(tile(id,index)),box,false,tint)

func slot(obj,a,col,height,foot,mirror):
 var s=sample(a,ATTACK[int(a.id)][col],height,mirror)
 obj.texture=s[0]
 obj.region_rect=s[4]
 obj.scale=s[1]/s[4].size
 obj.position=foot+Vector2((.5-s[2])*s[1].x,-.5*s[1].y)
 obj.flip_h=mirror
 obj.show()

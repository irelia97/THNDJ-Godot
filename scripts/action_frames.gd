extends RefCounted
# Existing skill timelines keep their indices. Each Q pose has its own sole
# anchor and scale, independent of raised weapons and trailing hair.
const Q=preload("res://scripts/q_sprites.gd")
var poses=preload("res://scripts/battle_poses.gd").new()
const MOON=[16,17,18,21]
const BLADE=[16,19,5,20,21,23]
const STANCES={3:[0,16,13,24,20],4:[0,16,22,23,18],5:[0,16,13,24,5]}
const LOAD_POSE=50
const RELEASE=51
const SETTLE=52
const RECOVER=53
const SWORD=[0,1,2,3,4,9,5,7,8,10,11,2,12,1,13,15,15,1,2,4,6,7,10,11,15]
const BRANCH=[0,1,2,3,4,6,5,7,0,3,6,4,2,5,0,4,0,1,3,4,7,6,0,4,2]
const PUNCH=[0,1,3,2,4,5,6,7,1,2,5,7,4,1,6,7,1,4,6,1,2,6,2,7,7]
const SPECIAL={3:12,6:11,10:8,11:14,12:12,14:10,18:11,21:10,22:12,23:14}
const BRIDGES={3:[1,12,7],4:[0,2,5],5:[2,9,11]}
func frame(id,index,height,flip=false):
 if index==RECOVER:return Q.hit(id,1,height,flip)
 if index>=LOAD_POSE:
  var key=BRIDGES[id][index-LOAD_POSE]
  if id==5:return Q.blade(key,height,flip)
  if id==4 or key==12:return Q.spell(key,height,flip)
  index=key
 if id==5:
  if index==0:return Q.sample(poses.dojo(0),height/562.,.54,flip)
  return Q.blade(SWORD[index],height,flip)
 if id==4:
  if index in [0,22,23]:
   var rect=[Rect2i(355,24,221,302),Rect2i(377,688,228,289),Rect2i(338,1036,284,256)][[0,22,23].find(index)]
   return Q.sample(Q.tile("party_chibi",rect),height/302.,.49,flip)
  return Q.spell(BRANCH[index],height,flip)
 if SPECIAL.has(index):return Q.spell(SPECIAL[index],height,flip)
 var pose=PUNCH[index]
 return Q.sample(poses.pose("mokou_combo",8+pose),height/294.,[.405,.46,.62,.55,.45,.57,.5,.45][pose],flip)

func draw(h,id,index,foot,height,flip=false,tint=Color.WHITE):
 var s=frame(id,index,height,flip)
 var box=Rect2(foot-s[1]*Vector2(s[2],1.),s[1])
 if s[3]:box.size.x*=-1.
 h.draw_texture_rect_region(s[0],box,s[4],tint)
 return box

func slot(obj,id,index,foot,height,flip=false):
 var s=frame(id,index,height,flip)
 obj.texture=s[0]
 obj.region_rect=s[4]
 obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 obj.material=null
 obj.scale=s[1]/s[4].size
 obj.flip_h=s[3]
 obj.position=foot+Vector2(.5-s[2],-.5)*s[1]

func sheathe(h,foot,height,rear,mirror,progress):
 var key=14 if rear and progress<.45 else (12 if progress<.78 else 13)
 Q.draw(h,Q.blade(key,height,mirror),foot)

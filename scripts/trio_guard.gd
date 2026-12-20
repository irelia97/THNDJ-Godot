extends "res://scripts/battle_idle.gd"
const Sprites=preload("res://scripts/q_sprites.gd")
# Impact and recovery have separate anchors. Airborne poses pivot at the torso.
func hurt(b,h,id,foot,height,tint,mirror=false):
 var s=Sprites.hit(id,0,height,mirror)
 var box=Sprites.draw(h,s,foot)
 if tint.a>0.:h.draw_texture_rect(b.mask_for(s[0]),box,false,tint)

func recover(h,id,foot,height,mirror):
 Sprites.draw(h,Sprites.hit(id,1,height,mirror),foot)

func airborne(h,id,center,height,mirror):
 var s=Sprites.hit(id,2,height,mirror)
 Sprites.draw(h,s,center+Vector2(0,s[1].y*.5))

func defend(b,h,id,foot,height,tint):
 if id==5:
  var block=Sprites.tile("youmu_pair",Rect2i(670,68,740,884))
  var box=Sprites.draw(h,Sprites.sample(block,height*.96/866.,.63,false),foot)
  if tint.a>0.:h.draw_texture_rect(b.mask_for(block),box,false,tint)
  return box
 var moon=id in [2,4]
 var crop=Rect2i(700,42,452,561) if moon else Rect2i(133,9,420,594)
 if id>=3:crop.position.y+=628
 var tex=Sprites.tile("qguard",crop)
 var s=Sprites.sample(tex,height*(1. if moon else .92)/crop.size.y,.42 if moon else .40,false)
 var box=Sprites.draw(h,s,foot)
 if tint.a>0.:h.draw_texture_rect(b.mask_for(tex),box,false,tint)
 if moon:
  var region=b.gesture({"id":id},1)
  var center=foot-Vector2(.49,.52)*height
  spin(h,b,region,center,height/410.,fposmod(b.g.idle_seconds*TAU*1.35,TAU))
 return box

# Project the entire rigid branch into a tilted plane in front of the seal.
func spin(h,b,region,center,scale,angle):
 var pivot=Vector2(106,164)
 var axis=Vector2(-50,-98).angle()
 var turn=Transform2D(angle-PI*.5-axis,Vector2.ZERO)
 var projection=Transform2D(Vector2(.72,0),Vector2(0,.94),center)
 var pose=projection*turn.scaled(Vector2.ONE*scale)
 h.draw_set_transform_matrix(pose)
 h.draw_line(Vector2(-11,-21),Vector2(56,107),Color("693821"),14.,true)
 h.draw_line(Vector2(-11,-21),Vector2(56,107),Color("b57943"),6.,true)
 var size=Vector2(120,145)
 h.draw_texture_rect_region(b.gesture_sheet,Rect2(-pivot,size),Rect2(region.position,size))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

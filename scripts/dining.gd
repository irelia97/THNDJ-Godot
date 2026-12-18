extends RefCounted
# Keep the event actors for speech, facing and save state. Their seated
# counterparts use fixed world positions independent of follower movement.
var table
var hidden=[]

func clear():
 if is_instance_valid(table):table.free()
 for part in hidden:
  if is_instance_valid(part):part.show()
 hidden.clear()

func sprite(g,parent,index,offset):
 var view=Sprite3D.new()
 view.texture=g.artwork("res://art/dining/diners%d.png"%index)
 view.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 view.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
 if index<6:
  view.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  view.pixel_size=1.22/view.texture.get_height()
  view.position=offset+Vector3(.08 if index in [0,2,3] else -.08,.83,0)
 else:
  view.rotation.x=-PI/2
  view.pixel_size=.80/view.texture.get_width()
  view.position=offset+Vector3(0,0,-.82)+Vector3(0,1,.6)*2.
 parent.add_child(view)
 return view

func sit_player(g):
 if not is_instance_valid(table):return
 table.get_child(0).show()
 for part in g.player.get_children():
  if part is Sprite3D and part.visible:
   hidden.append(part)
   part.hide()

func guest(g,node,id,file):
 var role=int(id.get_slice("/",1))
 if node.has_node("Dining"):node.get_node("Dining").free()
 if role not in [8,9] and file!="c食物1-小.png":return
 node.get_child(0).hide()
 node.get_child(1).hide()
 if role in [4,5] or id=="010/12/1":return
 var index=2 if role==8 else 5 if role==9 else 6+role%3
 sprite(g,node,index,Vector3.ZERO).name="Dining"

func begin(g,x,y,partner):
 # Map010/11/1 starts with Kaguya alone. Move route 88 changes
 # the player graphic to the seated cel only after the approach.
 var story=g.stage==5 and g.map_id==10
 for actor in ([partner] if story else [g.player,partner]):
  for part in actor.get_children():
   if part is Sprite3D and part.visible:
    hidden.append(part)
    part.hide()
 if is_instance_valid(table):return
 table=Node3D.new()
 g.world.add_child(table)
 table.position=g.at(x+y*int(g.m.w))
 var costume=3 if g.stage<2 else 0
 sprite(g,table,costume,Vector3.ZERO).visible=not story
 sprite(g,table,costume+1,Vector3(3,0,0))
 var menu=int(g.combat.state.variables.get("29",0))
 for i in 2:sprite(g,table,6+(menu+i)%3,Vector3(1.1+.8*i,0,0))

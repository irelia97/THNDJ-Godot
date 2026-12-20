extends "res://tests/chapter_two.gd"
var seen={}
var lines={}
var out="res://verification/reports/chapter_verified/"
func inspect_dialogue(branch):
 var key=g.route[g.stage][5]
 var label="%d_%s_%04d"%[branch,key.replace("/","-"),g.ix]
 if lines.has(label):return
 lines[label]=true
 g.actions.finish()
 var nodes={}
 for i in g.party.size():nodes["p"+str(i)]=g.party[i]
 for id in g.track.cast:nodes[id]=g.track.cast[id]
 var coords={}
 for id in nodes:
  var node=nodes[id]
  if not is_instance_valid(node) or not node.visible:continue
  var sprite=node.get_child(1)
  if not sprite.visible or sprite.modulate.a<.1:continue
  coords[id]=[snappedf(node.position.x,.01),snappedf(node.position.z,.01)]
 if key=="065/2/2":
  if g.ix in [78,120,213]:
   var cursor=g.ix
   var expected=g.player.position
   var old={78:Vector2i(9,22),120:Vector2i(8,22),213:Vector2i(8,17)}[cursor]
   for legacy in [false,true]:
    if legacy:
     g.cell=old.x+old.y*int(g.m.w)
     g.train.reset(g)
     if g.actions.poses.has("-1"):
      g.actions.poses["-1"][0]=old.x
      g.actions.poses["-1"][1]=old.y
    assert(g.save_game())
    g.restore()
    assert(g.mode=="talk" and g.ix==cursor and g.player.position==expected,str([cursor,legacy,g.mode,g.ix,g.player.position,expected]))
   print("Bridge reload OK ",cursor)
  if g.ix==75:assert(not coords.has("p0"))
  if g.ix==78:
   assert(g.player.position==Vector3(11.5,0,18.5))
   assert(g.track.cast["11"].position==Vector3(10.5,0,19.5))
  if g.ix==120:
   assert(g.actions.poses["5"][2]=="c梅莉.png" and g.actions.poses["6"][2]=="c莲子.png")
  if g.ix==213:assert(g.player.position==Vector3(10.5,0,10.5))
 if key=="061/17/1" and g.ix==2:assert(coords.size()==1)
 if key=="037/6/1":assert(g.player.position.z>23 and g.track.cast["2"].position.z>23)
 if key=="030/8/1":assert(coords.has("8"))
 var signature=str([branch,key,coords,g.cam.position.snapped(Vector3.ONE)])
 if seen.has(signature):return
 seen[signature]=true
 print("POSE ",label," ",lines.size()," ",JSON.stringify(coords)," ",g.item[1][0])
 if DisplayServer.get_name()=="headless":return
 DirAccess.make_dir_recursive_absolute(out)
 root.size=Vector2i(1280,720)
 g.title.hide()
 g.hud.hide()
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_webp(out+label+".webp",true,.94)==OK)
 g.hud.show()

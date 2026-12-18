extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(4,17)
 g.mode="field"
 g.restoring_map=true
 var count=0
 var carp=0
 for pt in [[2,25,51],[2,14,51],[2,34,51],[2,22,34],[2,3,3],[3,27,32],[3,25,1],[11,7,39],[14,10,3],[166,5,24]]:
  var id=pt[0]
  g.town.place(id,pt[1],pt[2])
  g.cam.size=8.
  g.cam.position=Vector3(pt[1]+.5,14,pt[2]+8.4)
  if id==2 and pt[1] in [14,34]:g.cam.size=5.
  if id==2 and pt[1]==25:
   print("Butterflies ",g.street.meadow.insects.size())
   assert(g.street.meadow.insects.size()>0)
  for fish in g.street.swimmers:
   if (id!=2 or pt[1]==25) and (id!=3 or pt[1]==27):count+=1
   var lane=fish.lane
   var sprite=fish.node.get_child(1)
   if lane==g.street.POOLS["011/28/1"]:
    assert(sprite.texture==g.field_art.people.foe_sheet("c鱼.png"))
    assert(sprite.texture!=g.field_sheet("c鱼.png"))
    carp+=1
   else:
    assert(sprite.texture==g.field_art.detail.effect_sheet("c鱼.png"))
   var directions={}
   for frame in 1200:
    g.street.swim(fish,frame*.05)
    var p=fish.node.position
    var z=p.z-.6*(p.y+.08)
    directions[int(fish.node.get_child(1).frame/4)]=true
    for dx in [-.53,0.,.53]:
     for dz in [-.29,.29]:
      var k=floori(p.x+dx)+floori(z+dz)*int(g.m.w)
      var cell=g.field_art.cells[k]
      var water=96. in cell if id in [2,3] else (449. in cell if id in [11,14] else 192. in cell)
      assert(water,str([id,lane,p,cell]))
   assert(directions.size()==2)
  for i in 2:
   g.street.tick(g,.7+i*1.64)
   if i==0 and id in [3,11] and pt[1] in [27,7]:await photo("river33-"+str(id)+"-"+str(pt[1])+"-"+str(i))
 assert(count==10 and carp==1)
 print("Nature OK ",count)
 g.queue_free()
 await process_frame
 await create_timer(.45).timeout
 quit()


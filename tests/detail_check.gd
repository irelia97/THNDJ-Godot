extends "res://tests/ring_check.gd"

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
 setup(4,3)
 g.mode="field"
 var points={2:[24,48],3:[55,14],4:[10,6],5:[19,11],6:[10,10],7:[10,10],8:[10,10],10:[19,10],11:[21,16],12:[9,6],13:[10,7],14:[10,7],15:[9,10],16:[6,6],17:[9,11],18:[10,10],19:[15,14],20:[10,10],21:[10,10],22:[10,10],23:[15,14],24:[19,11],25:[22,14],26:[20,27],27:[23,9],28:[15,14],29:[15,31],30:[12,19],166:[14,16],167:[43,12],168:[21,6],169:[12,16],173:[10,12]}
 for id in points:
  g.town.place(id,points[id][0],points[id][1])
  await photo("detail69-"+str(id))
  if id==13:
   var chest=g.chests[0][2]
   var lever=g.events.lever
   assert(chest.texture!=null and lever.texture!=null)
   for j in 4:
    chest.frame=j*4+1
    lever.frame=j*4+2
    await photo("detail69-switch"+str(j))
 print("DETAIL OK ",points.size())
 quit()

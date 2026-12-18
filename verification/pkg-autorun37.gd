extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://scene_audit_"+str(Time.get_ticks_usec())
 root.add_child(g)
 b=g.combat
 g.set_process(false)
 g.muted=true
 g.title.hide()
 # Keep a separated follower behind the leader across objective changes.
 for previous in [0,2,3,6,7,8,9,11,12,13,17,18,19,20,21,22,25,30]:
  setup(previous,0)
  var old=g.map_id
  var k=g.cell
  var back=k+int(g.m.w)
  if back>=g.m.w*g.m.h or g.passages.rim(g,back):back=k-1
  g.train.trail[1][0]=back
  g.party[1].position=g.at(back)
  g.player.get_child(1).frame=8
  g.finish_route()
  print("Stay ",previous," ",old," -> ",g.map_id," ",g.cell," ",g.train.trail)
  assert(g.map_id==old and g.cell==k and g.player.position==g.at(k))
  assert(g.player.get_child(1).frame==8 and g.train.trail[1][0]==back)
  assert(g.party[1].position==g.at(back))
 print("No transfer OK")
 # First dialogue after the transfer, after the scripted approach has settled.
 for row in [[1,2,2,29,35],[41,3,10,5,10],[5,3,3,64,15],[4,5,10,15,10],[42,5,11,26,35],[10,9,15,3,26],[31,9,3,13,34],[14,13,23,15,18],[15,14,19,15,18],[16,14,5,20,13],[23,19,24,7,15],[24,19,25,20,48],[26,20,27,59,18],[27,20,28,14,22],[28,21,21,9,16],[29,21,29,19,37]]:
  setup(row[0],row[1])
  g.finish_route()
  g.actions.finish()
  print("Drop ",row," ",g.mode," ",g.player.position," ",g.train.trail)
  assert(g.map_id==row[2] and g.cell==int(row[3]+row[4]*g.m.w))
  assert(g.player.position==g.at(g.cell) and g.train.trail[0][0]==g.cell)
  for j in g.party.size():
   assert(g.party[j].position==g.at(g.train.trail[j][0]))
  if row[0] not in [10,26]:assert(g.mode!="field")
 print("Transfers OK")
 for row in [[12,11,16,9,13,9,7],[22,10,22,9,18,9,10],[14,12,19,15,32,15,32]]:
  setup(row[0],row[1])
  g.town.place(row[2],row[3],row[4])
  g.actions.finish()
  assert(g.mode=="talk" and g.cell==int(row[5]+g.m.w*row[6]))
  var formation=g.train.trail.duplicate(true)
  var line=g.ix
  assert(g.save_game())
  g.restore()
  print("Restore ",row," ",g.cell," ",g.train.trail)
  assert(g.mode=="talk" and g.ix==line and g.cell==int(row[5]+g.m.w*row[6]))
  for j in formation.size():assert(g.party[j].position==g.at(formation[j][0]))
 DirAccess.remove_absolute(g.SAVE)
 setup(17,14)
 g.town.place(5,20,8)
 g.actions.finish()
 g.ix=9
 g.advance()
 g.dialogue.sync(g)
 g.dialogue.reveal(g)
 assert(g.actions.party_moving())
 var first=g.ix
 g.command(KEY_SPACE,true)
 g.repeat_dialogue(1.)
 assert(g.ix==first and g.actions.party_moving())
 g.actions.tick(2.)
 g.repeat_dialogue(1.)
 g.command(KEY_SPACE,false)
 assert(g.ix>first)
 print("Resume and confirm OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()


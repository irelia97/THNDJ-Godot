extends "res://tests/home_art.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://prop_review_%d.json"%OS.get_process_id()
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 g.muted=true
 root.add_child(g)
 g.title.hide()
 g.set_process(false)
 b=g.combat
 root.size=Vector2i(1920,1080)
 for row in [[41,3,7,11,13,[1,3,5]],[29,21,21,9,16,[1,4,14,17]],[22,10,22,9,18,[1,5]],[18,15,4,11,8,[1,3]],[21,18,4,11,8,[1,3]],[36,18,17,14,10,[1]],[5,4,10,5,10,[1,17]],[42,5,10,15,10,[1,23]]]:
  setup(21 if row[0]==36 else row[0],row[1])
  if row[0]==36:b.gain(g.events.db.honey,1,114)
  g.town.place(row[2],row[3],row[4],8)
  var before=g.player.position
  if row[0]==36:g.events.child()
  if g.ix==0:g.advance()
  assert(g.stage==row[0] and g.ix==1)
  for step in 60:
   if g.ix>row[5].max():break
   g.actions.finish()
   if row[0] in [18,21]:
    assert(g.track.cast["14"].position.z-g.player.position.z>1.6)
   if g.ix in row[5]:
    g.camera(true)
    g.hud.hide()
    print(row[0]," ",g.ix," ",g.player.position," ",g.actions.poses)
    await shot("prop-%d-%d"%[row[0],g.ix])
   if g.ix==row[5].max() or g.mode!="talk":break
   g.advance()
  if row[0]==36:
   assert(g.player.position.x<14 and g.party[1].position.x<g.player.position.x-1.)
   g.finish_side()
   assert(g.player.position==before)
 print("Review done")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

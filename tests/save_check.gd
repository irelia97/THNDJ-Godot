extends SceneTree
func _initialize():
 run.call_deferred()
func put(path,text):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(text)
 f.close()
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://migration-"+str(Time.get_ticks_usec())+".json"
 root.add_child(g)
 for label in ["pick","after"]:
  var raw=FileAccess.get_file_as_string("res://verification/saves/v0-"+label+".json")
  var old=g.saves.parse(raw)
  put(g.SAVE,raw)
  g.restore()
  assert(g.mode==old[2] and g.ix==old[3] and g.sel==old[5])
  assert(FileAccess.get_file_as_string(g.SAVE)==raw)
  assert(g.save_game())
  var backup=g.SAVE+".v0-"+raw.sha256_text().left(16)+".bak"
  assert(FileAccess.get_file_as_string(backup)==raw)
  DirAccess.remove_absolute(backup)
  var doc=g.saves.parse(FileAccess.get_file_as_string(g.SAVE))
  assert(doc.version==2 and doc.data.event_id==old[15])
  g.enter(1)
  g.restore()
  assert(g.stage==0 and g.mode==old[2] and g.ix==old[3])
  if label=="pick":
   var rows=g.route[0][4]
   rows.insert(0,["say",["","insert",""],[]])
   assert(g.saves.decode(g,old)[3]==old[3]+1)
   assert(g.saves.decode(g,doc)[3]==old[3]+1)
   rows.pop_front()
  else:
   doc.data.anchor="removed"
   put(g.SAVE,JSON.stringify(doc))
   g.restore()
   assert(g.mode=="field" and g.ix==0 and g.combat.state.variables["41"]==2)
  var renamed=doc.duplicate(true)
  renamed.data.state.loot["旧名"]=3
  renamed.data.item_ids["旧名"]="Items/1"
  assert(g.saves.decode(g,renamed)[12].loot["速效绷带"]==3)
  var incomplete=doc.duplicate(true)
  incomplete.data.erase("state")
  doc.version=99
  for bad in [JSON.stringify(doc),JSON.stringify(incomplete),"{broken"]:
   put(g.SAVE,bad)
   g.enter(1)
   g.restore()
   assert(g.stage==1 and not g.save_game())
   assert(FileAccess.get_file_as_string(g.SAVE)==bad)
 DirAccess.remove_absolute(g.SAVE)
 for label in ["v0-field","v0-auto","v0-late","v0-end","v1-battle"]:
  var raw=FileAccess.get_file_as_string("res://verification/saves/"+label+".json")
  var auto=label in ["v0-auto","v0-late"]
  var path=g.SAVE+(".auto" if auto else "")
  put(path,raw)
  var old=g.saves.parse(raw)
  var fields=g.saves.decode(g,old)
  assert(not fields.is_empty(),g.saves.error)
  g.enter(1)
  g.restore(auto)
  var expected_stage=32 if label=="v0-end" else fields[0]
  var expected_mode="field" if label=="v0-end" else fields[2]
  if label=="v0-end":assert(fields[0]==30 and fields[2]=="end" and g.combat.state.variables["25"]==22)
  assert(g.stage==expected_stage and g.map_id==fields[13])
  assert(FileAccess.get_file_as_string(path)==raw)
  if auto:
   assert(g.mode!="checkpoint")
   assert(g.save_game())
   var resumed=[g.stage,g.mode,g.ix]
   g.enter(1)
   g.restore()
   assert([g.stage,g.mode,g.ix]==resumed)
   DirAccess.remove_absolute(g.SAVE)
  else:
   assert(g.mode==expected_mode and g.cell==fields[1])
   assert(g.save_game())
   var backup=path+"."+label.left(2)+"-"+raw.sha256_text().left(16)+".bak"
   assert(FileAccess.get_file_as_string(backup)==raw)
   DirAccess.remove_absolute(backup)
   var doc=g.saves.parse(FileAccess.get_file_as_string(path))
   assert(doc.version==2)
   g.enter(1)
   g.restore()
   assert(g.stage==expected_stage and g.mode==expected_mode)
   if label=="v0-field":
    var returning=doc.duplicate(true)
    returning.data.event_id="003/34/1"
    returning.data.map=11
    returning.data.layout=g.saves.layout(g.data.maps["11"])
    returning.data.cell=149
    returning.data.state.variables["25"]=9
    assert(g.saves.decode(g,returning)[15]=="011/23/1")
    returning.data.state.variables["25"]=10
    assert(g.saves.decode(g,returning)[15]=="003/34/1")
    var w=int(g.m.w)
    doc.data.layout[0]=w+9
    doc.data.cell=int(g.cell)/w*(w+9)+int(g.cell)%w
    assert(g.saves.decode(g,doc)[1]==g.cell and g.saves.relocated)
    doc.data.cell=-1
    assert(g.saves.decode(g,doc)[3]==0 and g.saves.fallback)
   if label=="v1-battle":
    assert(g.combat.state.team[0].hp==fields[12].team[0].hp)
    var line=g.events.line
    g.key(KEY_ENTER)
    assert(g.events.line!=line)
    old.data.state.erase("forced")
    old.data.state.team[0].erase("limits")
    var fixed=g.saves.decode(g,old)[12]
    assert(fixed.forced==[] and fixed.team[0].limits.size()==2)
    doc.data.battle_schema=999
    assert(g.saves.decode(g,doc).is_empty())
    doc.data.battle_schema=1
    doc.data.state.foes[0].id=-1
    assert(g.saves.decode(g,doc).is_empty())
  if "--capture" in OS.get_cmdline_user_args():
   for i in 3:await process_frame
   await RenderingServer.frame_post_draw
   var frame=root.get_texture().get_image()
   assert(frame.save_png("res://verification/saves/"+label+".png")==OK)
  print("Loaded ",label," ",g.stage," ",g.mode)
  DirAccess.remove_absolute(path)
 print("Save migration OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.35).timeout
 g.queue_free()
 await process_frame
 quit()

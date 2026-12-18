extends "res://tests/ring_check.gd"

func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://fx_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(14,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 var template=b.state.duplicate(true)
 var folder=OS.get_environment("TH_PREVIEW_DIR")+"/"
 DirAccess.make_dir_recursive_absolute(folder)
 root.content_scale_size=Vector2i(1280,720)
 root.size=root.content_scale_size
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 g.clear_curtain()
 await process_frame
 var runs=[]
 for key in b.db.skills:
  var n=int(key)
  var index=2 if n in [37,38,39,40,41,42] else (1 if n in [15,16,17,22,23,25,27,29,31,33] else 0)
  runs.append([index,key,null])
 var used={}
 for group in b.db.groups.values():
  for unit in group:
   for cmd in unit.actions:
    if int(cmd.kind)!=1:continue
    var key=str(int(cmd.skill_id))
    var name=str(int(unit.id))+"-"+key
    if used.has(name):continue
    used[name]=true
    runs.append([3,key,unit])
 for key in b.db.enemy_skills:
  if not runs.any(func(r):return r[0]==3 and r[1]==key):runs.append([4,key,b.db.groups["27"][0]])
 print("Planned ",runs.size())
 var selected=OS.get_cmdline_user_args()
 for idx in runs.size():
  var job=runs[idx]
  var enemy=job[0]>=3
  var spell=(b.db.enemy_skills if enemy else b.db.skills)[job[1]]
  var n=int(job[1])
  var id=str(job[0])+"-"+str(int(job[2].id) if enemy else job[0])+"-"+job[1]
  if not selected.has(id):continue
  var path=folder+id+"/"
  if FileAccess.file_exists(path+"data.json"):continue
  DirAccess.make_dir_recursive_absolute(path)
  b.state=template.duplicate(true)
  b.events.clear()
  b.tracks.clear()
  b.stationary.clear()
  b.collapse_queue.clear()
  b.elapsed=0.
  b.ring.reset(g)
  var team=b.state.team
  var caster
  if enemy:
   caster=job[2].duplicate(true)
   b.ai.init_unit(caster)
   caster.hp=int(caster.maxhp*.42) if spell.power<0 else caster.maxhp
   caster.at=0
   caster.guard=false
   b.state.foes=[caster]
  else:
   b.state.who=job[0]
   caster=team[job[0]]
   if spell.power<0:
    for member in team:member.hp=int(member.maxhp*.42)
   if spell.scope==5:
    team[1].hp=0
    team[1].effects["1"]=0
    b.state.ally=1
  seed(813+n)
  var prep=20 if spell.get("cast",0)>0 else 8
  caster.rt=1
  caster.rtp=1
  if prep==20:caster.casting={"kind":1,"skill_id":n,"target_slot":0}
  g.clock=0.
  b.update_fx(g.hud)
  g.hud.queue_redraw()
  await RenderingServer.frame_post_draw
  var still=root.get_texture().get_image().save_jpg_to_buffer(.94)
  for i in prep:
   var stream=FileAccess.open(path+"%04d.jpg"%i,FileAccess.WRITE)
   stream.store_buffer(still)
   stream.close()
  caster.erase("casting")
  if enemy:
   caster.casting={"kind":1,"skill_id":n,"target_slot":0}
   b.ai.run(b,caster)
  else:
   b.sequence(caster,b.skill_targets(caster,spell,b.state.foes[0]),spell,true)
  var last=b.next_tick()
  var light=b.tracks[0].get("light",{})
  print("Rendering ",id," ",spell.name," ",last)
  var hits=[]
  for hit in light.get("hits",[]):hits.append(int(hit+light.start)+prep)
  var plans=[]
  for entry in light.get("cast_list",[]):plans.append(entry[1])
  var tail=80 if light.get("xufu",false) else 10
  for tick in last+tail:
   b.elapsed=tick/40.
   g.clock=b.elapsed
   b.update_fx(g.hud)
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(path+"%04d.jpg"%(tick+prep),.94)==OK)
  var data={"id":id,"unit":caster.name,"img":caster.get("img",""),"skill":n,"frames":last+tail+prep,"prep":prep,"hits":hits,"plans":plans,"type":light.get("kind",""),"dash":light.get("dash",false)}
  var file=FileAccess.open(path+"data.json",FileAccess.WRITE)
  file.store_string(JSON.stringify(data))
  file.close()
 print("Review OK")
 g.queue_free()
 await create_timer(.7).timeout
 quit()

extends ColorRect
# Event tones are measured in twentieths of a second. Keep the outgoing
# map alive through its wait and load the next one behind the opaque cover.
var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/scene_cuts.json"))
var active=false
var opening=false
var elapsed=0.
var fade=0.
var delay=0.
var swap_time=0.
var resume=""
var local_in=0.
var g
var doors=JSON.parse_string(FileAccess.get_file_as_string("res://assets/door_transfers.json"))
var door=[]
var door_sprite
var walk_origin
var continue_guide=false

func begin_door(game,row,guide):
 if active:return false
 if DisplayServer.get_name()=="headless" and not "--test-doors" in OS.get_cmdline_user_args():return false
 g=game
 var cell=int(row[0]+row[1]*g.m.w)
 for event in g.passages.maps[str(g.map_id)].cells.get(str(cell),[]):
  var page=g.passages.page(event,g.combat.state)
  if page==null or not doors.pages.has(page.id):continue
  var spec=doors.pages[page.id]
  if spec[1][0]!=row[2]:continue
  door=spec
  door_sprite=null
  for npc in g.npcs:
   if npc[1]==page.id and npc[2].visible:door_sprite=npc[2].get_child(1)
  resume=g.mode
  continue_guide=guide
  g.town.auto=false
  g.walk=[]
  g.stop_repeat()
  g.mode="crossing"
  active=true
  opening=false
  elapsed=0.
  delay=0.
  walk_origin=g.player.position
  # Switch 2 can suppress the opening motion. The threshold still makes sound.
  var sound=g.field_art.town_art.entrance_sound(g.map_id,int(spec[1][0]),doors.sound)
  g.effect(sound)
  if spec[0]==2 or not g.combat.state.flags.get("2",0):
   for step in doors.steps:delay+=step[1]
  if spec[0]==2:delay+=.2
  fade=spec[2] if spec.size()>2 else g.media.motion.scene_fade_seconds
  swap_time=delay+(maxf(fade,spec[3]) if spec.size()>3 else fade)
  color=Color.BLACK
  modulate.a=0.
  show()
  return true
 return false

func animate_door():
 if g.map_id in [3,5,24] and door[0]==1 and delay>0.:
  var material=g.field_art.materials.get("dojo" if door[1][0]==19 else "houses")
  if material:
   material.set_shader_parameter("entry_motion",Vector2(door[1][0],smoothstep(0.,.3,elapsed)))
 var cursor=0.
 for step in doors.steps:
  cursor+=step[1]
  if elapsed<cursor:
   if is_instance_valid(door_sprite):door_sprite.frame=int(step[0])*4+door_sprite.frame%4
   return
 if door[0]==2:
  var k=clampf((elapsed-cursor)/.2,0.,1.)
  g.player.position=walk_origin+Vector3(0,0,k)
  g.player.get_child(1).frame=int(k*4)%4

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(1280,720)
 hide()

var callback=Callable()
var post_wait=0.
func enabled():
 return DisplayServer.get_name()!="headless" or "--test-transitions" in OS.get_cmdline_user_args()

func paired(game,key,number,change,at=-1):
 if active or not enabled():return false
 var count=0
 var found=false
 var moved=false
 var result_prompt=false
 var hold=0.
 post_wait=0.
 local_in=0.
 for row in data.get(key,[]):
  if at>=0 and (row[0]!=at or not game.passes(row[4])):continue
  var v=row[3]
  if row[2]==223 and v[0]==-255:
   if count==number:
    found=true
    fade=v[4]/20.
   count+=1
  elif found:
   if row[2]==201:moved=true
   if row[2]==249:result_prompt=true
   if row[2]==106 and not result_prompt:
    if moved:post_wait+=v[0]/20.
    else:hold+=v[0]/20.
   if row[2]==223 and v[0]==0:
    local_in=v[4]/20.
    break
 if not found:return false
 g=game
 callback=change
 resume=g.mode
 active=true
 opening=false
 elapsed=0.
 delay=0.
 swap_time=maxf(fade,hold)
 color=Color.BLACK
 modulate.a=0.
 g.stop_repeat()
 g.mode="crossing"
 show()
 return true

# Map002 tone runs concurrently with its initial wait, including after a skip.
func open_forest(game):
 if not enabled() or active:return
 for row in data[game.route[game.stage][5]]:
  if row[0]!=0 or row[2]!=223 or row[3][0]!=0:continue
  g=game
  fade=row[3][4]/20.
  elapsed=0.
  delay=0.
  local_in=0.
  color=Color.BLACK
  modulate.a=1.
  resume=g.mode
  g.stop_repeat()
  g.mode="crossing"
  active=true
  opening=true
  show()
  return

# The merchant exit uses waits and transfer without an explicit tone command.
func fade_local(game,change):
 if active or not enabled():return false
 g=game
 callback=change
 resume=g.mode
 active=true
 opening=false
 elapsed=0.
 delay=0.
 fade=.4
 swap_time=fade
 local_in=.55
 post_wait=0.
 color=Color.BLACK
 modulate.a=0.
 g.stop_repeat()
 # Keep drawing the outgoing battle or narration until the cover is opaque.
 show()
 return true

# Ordinary exits without a scripted fade. Change maps only under full black.
func map_change(game,destination,change,guide=false):
 if game.map_id==destination or game.restoring_map or game.cinema.active or game.cinema.cover.a>0. or game.mirror.visible:return false
 if not fade_local(game,change):return false
 fade=.22
 swap_time=fade
 local_in=.30
 continue_guide=guide
 g.town.auto=false
 g.walk=[]
 g.mode="crossing"
 return true

func begin(game):
 if active:return false
 if DisplayServer.get_name()=="headless" and not "--test-transitions" in OS.get_cmdline_user_args():return false
 g=game
 var key=g.route[g.stage][5]
 var wait_before=0.
 var wait_after=0.
 var tone=0.
 var transfer=false
 local_in=0.
 for row in data.get(key,[]):
  if row[0]!=g.ix or not g.passes(row[4]):continue
  if g.cinema.owns(g,row[1]):
   if row[2]==223 and row[3][0]==-255:
    tone=-255
    fade=.001
    local_in=1.
   continue
  var v=row[3]
  match int(row[2]):
   106:
    if tone==0:wait_before+=v[0]/20.
    elif not transfer and local_in==0:wait_after+=v[0]/20.
   223:
    if abs(v[0])==255:
     tone=v[0]
     fade=v[4]/20.
    elif tone!=0:local_in=v[4]/20.
   201:transfer=true
 if transfer and key=="003/15/1" and tone==0:return fade_local(g,g.finish_route)
 if tone==0:return false
 delay=wait_before
 swap_time=delay+maxf(fade,wait_after)
 color=Color.WHITE if tone>0 else Color.BLACK
 modulate.a=0.
 elapsed=0.
 active=true
 opening=false
 g.stop_repeat()
 g.mode="crossing"
 show()
 return true

func tick(seconds):
 elapsed+=seconds
 if not opening:
  if not door.is_empty():animate_door()
  modulate.a=smoothstep(delay,delay+maxf(.001,fade),elapsed)
  if elapsed<swap_time:return
  modulate.a=1.
  g.actions.finish()
  if callback.is_valid():
   var change=callback
   callback=Callable()
   g.mode=resume
   change.call()
  elif door.is_empty():g.finish_route()
  else:
   var dest=door[1]
   g.mode=resume
   g.town.place(int(dest[0]),dest[1],dest[2])
   if g.mode=="field" and dest[3]!=0:
    g.player.get_child(1).frame=(int(dest[3])/2-1)*4
    g.train.trail[0][1]=int(dest[3])/2-1
   local_in=0.
   door=[]
  resume=g.mode
  g.mode="crossing"
  opening=true
  elapsed=0.
  delay=post_wait
  post_wait=0.
  if local_in>0:fade=local_in
  elif resume in ["talk","pick"]:
   var wait_time=0.
   for row in data.get(g.route[g.stage][5],[]):
    if row[0]!=0 or not g.passes(row[4]):continue
    if row[2]==106:wait_time+=row[3][0]/20.
    if row[2]==223 and row[3][0]==0:
     delay=wait_time
     fade=row[3][4]/20.
     break
  return
 modulate.a=1.-smoothstep(delay,delay+maxf(.001,fade),elapsed)
 if elapsed<delay+fade:return
 hide()
 active=false
 g.mode=resume
 if continue_guide:
  continue_guide=false
  if resume=="field":g.town.guide()
  elif g.stage==43:g.combat.state.resume_guide=true
 g.dialogue.sync(g)


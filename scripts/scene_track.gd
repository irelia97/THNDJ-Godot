extends RefCounted
var g
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/stage.json"))
var cast={}
var focus=null
var art=""
var timer=0.
var highlight=null
var displaced=[]
func take_role(id):
 for npc in g.npcs:
  if npc[1].get_slice("/",1)==id and npc[2].visible:
   displaced.append([npc[2],npc[1]])
   npc[2].hide()
func clear():
 g.town.dining.clear()
 for record in displaced:
  if is_instance_valid(record[0]) and record[0].get_meta("page",record[1])==record[1]:record[0].show()
 displaced.clear()
 for person in cast.values():
  if is_instance_valid(person):person.free()
 cast.clear()
 focus=null
 highlight=null
 for actor in g.party:actor.show()
# Common events 14 and 15 bracket the cutaway between the well and sewer.
func cutaway():
 return (g.map_id==10 and g.route[g.stage][5]=="010/11/3") or (g.map_id==16 and g.stage==10 and g.ix<=3)
func performance_frame(file,index):
 # Keep the MOD pattern in saves. Only the HD performance follows the dialogue.
 if g.field_art.detail.map_id and g.stage==28 and file=="c辉夜动作1.png" and index==5:
  if g.ix in [69,70,71]:return 7
  if g.ix in [73,74]:return 8
 return index

func frame():
 highlight=null
 focus=null
 var data=db[g.stage][1].get(str(g.ix-1))
 if data==null:return
 var who=data[0]
 var roles=data[1]
 var names=["妹红","辉夜","妖梦"]
 for i in g.party.size():
  var found=false
  for id in roles:
   # The seated sprite sheet is shared by both leads.
   if g.route[g.stage][5]=="010/11/1" and id=="11":
    if i==1:found=true
   elif g.stage==28 and id=="4" and roles[id][2]=="c辉夜动作1.png":
    if i==2 and int(roles[id][3]) in [5,6]:found=true
   elif names[i] in roles[id][2]:found=true
  g.party[i].visible=not cutaway() and not found and (i==0 or not g.combat.state.flags.get("20",0))
 for id in cast:
  if not g.actions.poses.has(id):cast[id].hide()
 highlight=null
 for id in roles:
  if g.stage==31 and g.ix<=4 and id=="12":
   g.party[1].visible=not g.combat.state.flags.get("20",0)
   continue
  if g.actions.poses.has(id):
   if who==id and cast.has(id):
    highlight=cast[id]
    focus=highlight.position
   continue
  var row=roles[id]
  if row[0]<0 or row[1]<0 or row[0]>=g.m.w or row[1]>=g.m.h:continue
  var cell=int(row[0]+row[1]*g.m.w)
  if not cast.has(id):
   cast[id]=g.actor(row[2],cell)
  var actor=cast[id]
  take_role(id)
  actor.show()
  var sprite=actor.get_child(1)
  sprite.texture=g.field_sheet(g.media.animation.scene_images.get(row[2],row[2]),false,"%03d/%s/1"%[g.map_id,id])
  sprite.frame=performance_frame(row[2],clampi(int(row[3]),0,15))
  g.ground_pose(sprite,row[2])
  if g.field_art.detail.map_id:g.field_art.detail.stage_actor(g,actor,"%03d/"%g.map_id+id+"/1",row[2])
  var dest=g.at(cell)
  if actor.has_meta("motion"):actor.get_meta("motion").kill()
  var tw=actor.create_tween()
  tw.tween_property(actor,"position",dest,minf(g.media.motion.cast_max_seconds,actor.position.distance_to(dest)*g.media.motion.cast_seconds_per_tile))
  actor.set_meta("motion",tw)
  if who==id:
   highlight=actor
   focus=dest
 if who.is_valid_int() and int(who)<0:
  var index=-int(who)-1
  if index<g.party.size():highlight=g.party[index]
 elif highlight==null and who!="0":
  for npc in g.npcs:
   if npc[1].get_slice("/",1)==who:highlight=npc[2]
 if g.map_id==10 and g.route[g.stage][5]=="010/11/1" and cast.has("11"):
  g.town.dining.begin(g,13,8,cast["11"])
  if g.actions.clips.is_empty() and g.actions.poses.get("-1",[0,0,""])[2]=="c妹红动作1.png":
   g.town.dining.sit_player(g)
 # These two cels already contain the kneeling character as well as the patient.
 if g.stage==28 and roles.has("4") and roles["4"][2]=="c辉夜动作1.png" and int(roles["4"][3]) in [5,6]:
  # Scripted move routes can retain ownership across multiple dialogue lines.
  if cast.has("4"):
   var pair=cast["4"].get_child(1)
   pair.frame=performance_frame(roles["4"][2],int(roles["4"][3]))
  if cast.has("8"):cast["8"].hide()
  if who=="8":highlight=cast.get("4")
 if is_instance_valid(highlight) and highlight.visible:focus=highlight.position
func paint(h):
 if g.mode=="reveal":
  var alpha=reveal_alpha(timer)
  h.box(0,0,1280,720,Color(.04,.07,.10,.85*alpha))
  h.art(art,160,0,960,720,alpha)

func begin_reveal(file):
 art=file
 # Decode and upload before the fade clock starts.
 g.artwork(art)
 timer=0.
 g.stop_repeat()
 g.mode="reveal"

func duration():
 return g.media.motion.reveal_hold_seconds+2.*g.media.motion.reveal_fade_seconds

func tick_reveal(dt):
 var fade=g.media.motion.reveal_fade_seconds
 var end_hold=duration()-fade
 var seconds=dt/Engine.time_scale
 if timer<fade:
  timer=fade if timer+seconds>=fade-.000001 else timer+seconds
 elif timer<end_hold:
  timer=minf(end_hold,timer+dt)
 else:
  timer+=seconds
 if timer>=duration():g.advance(false,true)

func reveal_alpha(t):
 return smoothstep(0.,maxf(.01,g.media.motion.reveal_fade_seconds),minf(t,duration()-t))

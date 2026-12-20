extends RefCounted
var g
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/stage.json"))
var cast={}
var focus=null
var art=""
var timer=0.
var highlight=null
var displaced=[]
var bedside=[]
func take_role(id):
 for npc in g.npcs:
  if npc[1].get_slice("/",1)==id and npc[2].visible:
   displaced.append([npc[2],npc[1]])
   npc[2].hide()
func clear():
 for rec in bedside:
  if is_instance_valid(rec[0]):
   rec[0].position=rec[1]
   rec[0].get_child(1).frame=rec[2]
 bedside.clear()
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
  return 5
 return index

# A checkpoint can retain the entrance command in history without its final
# actor pose. Rebuild from the current line only after the live movement ends.
func restore_yuyuko(roles,refresh=false):
 if not roles.has("4") or g.actions.clips.any(func(c):return c[0]=="4"):return
 var row=roles["4"]
 if g.stage==30 and g.map_id==29:
  if g.ix<40 or not g.combat.state.flags.get("51",0) or row[2]!="c幽幽子.png":return
 elif g.stage==28 and g.map_id==28:
  if row[2]!="c辉夜动作1.png":return
 else:return
 var p=g.actions.pose("4")
 var actor=cast.get("4")
 var pattern=int(row[3])
 if not refresh and is_instance_valid(actor) and actor.visible and p[5]==255 and p[2]==row[2] and actor.position.is_equal_approx(Vector3(row[0]+.5,0,row[1]+.5)):
  var sprite=actor.get_child(1)
  if sprite.visible and sprite.texture and sprite.modulate.a==1. and sprite.frame==pattern:return
 if not is_instance_valid(actor):cast.erase("4")
 p[0]=row[0]
 p[1]=row[1]
 p[2]=row[2]
 p[3]=(1+pattern/4)*2
 p[4]=pattern%4
 p[5]=255
 g.actions.draw_pose("4",p,g.actions.location(p))
 cast["4"].get_child(1).show()

# The report dissolves while the interpreter is still on the preceding
# line. Rebind the live actor before the mask exposes the stage.
func resume_report():
 if g.stage!=30 or g.map_id!=29 or g.ix!=166:return
 restore_yuyuko(db[30][1]["166"][1],true)

func frame():
 highlight=null
 focus=null
 var data=db[g.stage][1].get(str(g.ix-1))
 if data==null:return
 var who=data[0]
 var roles=data[1]
 restore_yuyuko(roles)
 # The offstage speaker has an event record but is still fully transparent.
 # Command 189 owns her first visible frame.
 if g.stage==29 and g.map_id==21 and g.ix<=38:
  roles=roles.duplicate()
  roles.erase("4")
  take_role("4")
  if cast.has("4"):cast["4"].hide()
  if who=="4":who="0"
 var names=["妹红","辉夜","妖梦"]
 if g.stage>=g.second.initial_stage:g.train.visibility(g)
 for i in g.party.size():
  if g.stage>=g.second.initial_stage and i>0:continue
  var found=false
  for id in roles:
   # The seated sprite sheet is shared by both leads.
   if g.route[g.stage][5]=="010/11/1" and id=="11":
    if i==1:found=true
   elif g.stage==28 and id=="4" and roles[id][2]=="c辉夜动作1.png":
    if i==2 and int(roles[id][3]) in [5,6]:found=true
   elif names[i] in roles[id][2]:found=true
  g.party[i].visible=not cutaway() and not found and (i==0 or not g.combat.state.flags.get("20",0))
 # Map029 uses separate event actors. Static snapshots combine mutually
 # exclusive routes, so use only the live event poses for the party.
 if g.stage==30 and g.map_id==29:
  for i in g.party.size():g.party[i].visible=i==0 and g.ix<=175
  for id in ["2","3","4","5"]:
   if not g.actions.poses.has(id):
    var pose=g.actions.pose(id)
    g.actions.draw_pose(id,pose,g.actions.location(pose))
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
  var y=39-row[1] if g.stage==14 and id in ["18","19"] else row[1]
  var cell=int(row[0]+y*g.m.w)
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
  var dest=g.actions.stage_position(id,g.at(cell))
  if actor.has_meta("motion"):actor.get_meta("motion").kill()
  var tw=actor.create_tween()
  tw.tween_property(actor,"position",dest,minf(g.media.motion.cast_max_seconds,actor.position.distance_to(dest)*g.media.motion.cast_seconds_per_tile))
  actor.set_meta("motion",tw)
  if g.stage==29 and g.map_id==21 and id=="2" and g.ix<=3 and not g.hd.is_empty():
   resting(actor,g.ix==3)
  if who==id:
   highlight=actor
   focus=dest
 if who.is_valid_int() and int(who)<0:
  var index=-int(who)-1
  if index<g.party.size():highlight=g.party[index]
 elif highlight==null and who!="0":
  # Move commands can own a live speaker absent from the static frame.
  if is_instance_valid(cast.get(who)) and cast[who].visible:
   highlight=cast[who]
  else:
   for npc in g.npcs:
    if npc[1].get_slice("/",1)==who and npc[2].visible:
     highlight=npc[2]
     break
 if g.map_id==10 and g.route[g.stage][5]=="010/11/1" and cast.has("11"):
  g.town.dining.begin(g,13,8,cast["11"])
  if g.actions.clips.is_empty() and g.actions.poses.get("-1",[0,0,""])[2]=="c妹红动作1.png":
   g.town.dining.sit_player(g)
 # These two cels already contain the kneeling character as well as the patient.
 if g.stage==28 and roles.has("4") and roles["4"][2]=="c辉夜动作1.png" and int(roles["4"][3]) in [5,6]:
  # Scripted move routes can retain ownership across multiple dialogue lines.
  if cast.has("4"):
   var pair=cast["4"].get_child(1)
   # During the two blinks, only the timed route may switch the eyelids.
   if not g.actions.clips.any(func(c):return c[0]=="4"):
    pair.frame=performance_frame(roles["4"][2],int(roles["4"][3]))
    g.ground_pose(pair,roles["4"][2])
  if cast.has("8"):cast["8"].hide()
  if who=="8":highlight=cast.get("4")
 # The sick child's quilt extends one tile past the original event.
 # Stage the visitors beside it until finish_side restores exploration.
 if g.stage in [36,37,38] and g.field_art.detail.map_id==17:
  for i in g.party.size():
   var visitor=g.party[i]
   var body=visitor.get_child(1)
   if i>=bedside.size():bedside.append([visitor,visitor.position,body.frame])
   visitor.position=Vector3(13.45-1.06*i,0,10.48+.28*i)
   body.frame=8
 g.train.separate(g)
 if g.stage>=g.second.initial_stage:g.second.scene_frame()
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

var waking_eyes:Texture2D
func resting(actor,awake):
 actor.get_child(0).hide()
 actor.get_child(1).hide()
 var quilt=actor.get_node_or_null("Futon")
 if quilt==null:
  quilt=Sprite3D.new()
  quilt.name="Futon"
  quilt.texture=preload("res://scripts/q_sprites.gd").tile("youmu_pair",Rect2i(198,18,354,988))
  quilt.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  quilt.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
  quilt.pixel_size=.00242
  quilt.scale.x=1.19
  quilt.position=Vector3(0,1,.6)*1.3+Vector3(0,0,.05)
  actor.add_child(quilt)
 quilt.show()
 if not awake:return
 if waking_eyes==null:
  var image=Image.new()
  var eye='<path d="M-19 -3 Q0 -14 19 -3 Q13 13 0 13 Q-14 13 -19 -3" fill="#fff6ef"/><ellipse rx="12" ry="11" fill="#324361"/><ellipse cy="5" rx="9" ry="6" fill="#6598c1"/><ellipse cy="-1" rx="5" ry="8" fill="#19233c"/><circle cx="-5" cy="-4" r="3" fill="white"/><path d="M-23 -6 Q-2 -16 21 -6 L18 -1 Q-1 -8 -18 -1Z" fill="#301e27"/>'
  var err=image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="354" height="988"><g transform="translate(148 210)">'+eye+'</g><g transform="translate(225 210)">'+eye+'</g></svg>')
  assert(err==OK)
  image.generate_mipmaps()
  waking_eyes=ImageTexture.create_from_image(image)
 if not actor.has_node("Eyes"):
  var eyes=quilt.duplicate()
  eyes.name="Eyes"
  eyes.texture=waking_eyes
  eyes.position+=Vector3(0,1,.6)*.02
  actor.add_child(eyes)
 actor.get_node("Eyes").show()

func leave_bed(actor):
 actor.get_node("Futon").hide()
 if actor.has_node("Eyes"):actor.get_node("Eyes").hide()
 actor.get_child(0).show()
 actor.get_child(1).show()

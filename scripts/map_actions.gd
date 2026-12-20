extends RefCounted
# Time is measured in MOD map updates. Store scalar poses, never scene nodes, in saves.
var g
var poses={}
var clips=[]
var ready={}
var elapsed=0.
var barrier=0.
var pan=Vector2.ZERO
var target_pan=Vector2.ZERO
var pan_end=0.
var scripted=false
var sound=AudioStreamPlayer.new()
var fps=40.
var stepping={}
var blocked=false

var expressions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sewer_scene.json"))
var emotes=[]
var reactions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/story_reactions.json"))

func _init():
 expressions.animations.merge(reactions.animations)

func dialogue_reactions(key,index,late):
 var track=reactions.tracks.get(("late/" if late else "early/")+key,{})
 for command in track.get(str(index),[]):
  expression(command)
  if command[1]==534:barrier+=80.
# Commands 207 immediately precede waits or movement routes, sometimes in groups.
func expression(command):
 var spec=expressions.animations.get(str(int(command[1])))
 if spec==null:
  if command[1]==67:transfer_at(str(int(command[0])))
  return
 emotes.append([str(int(command[0])),spec,barrier])
 for cue in spec[3]:clips.append(["expression",barrier+2*cue[0],0.,cue,[],0])

func emote_before(index):
 while expressions.commands.has(str(index-1)):
  index-=1
  var command=expressions.commands[str(index)]
  var spec=expressions.animations[str(int(command[1]))]
  emotes.append([str(int(command[0])),spec,barrier])
  for cue in spec[3]:clips.append(["expression",barrier+2*cue[0],0.,cue,[],0])

# Command 207/67 shares its 30 cels and sound with animation 68.
# Anchor the effect to the event even during the initial zero-opacity wait.
const TRANSFERS={"010/11/3":[144,"18"],"021/2/1":[188,"4"],"029/1/1":[589,"2"],"029/8/1":[412,"9"]}
var transfer_texture
func transfer_before(event,index):
 var entry=TRANSFERS.get(event)
 if event=="028/4/1":entry={116:[116,"6"],229:[229,"5"]}.get(index)
 if entry==null or index!=entry[0]:return
 transfer_at(entry[1])

func transfer_at(id):
 var p=pose(id)
 if p.is_empty():return
 var fx=g.combat.db.fx["68"]
 if transfer_texture==null:
  var image=Image.load_from_file("res://assets/"+fx[0])
  image.convert(Image.FORMAT_RGBA8)
  var bytes=image.get_data()
  for i in range(0,bytes.size(),4):
   var value=maxi(bytes[i],maxi(bytes[i+1],bytes[i+2]))
   if value>0:
    for k in 3:bytes[i+k]=bytes[i+k]*255/value
   bytes[i+3]=bytes[i+3]*value/255
  image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,bytes)
  transfer_texture=ImageTexture.create_from_image(image)
 var start=barrier
 emotes.append([id, [fx[0],2,fx[1]],start,location(p)])
 clips.append(["expression",start,0.,[0,"item_recover",1.,.8],[],0])
 clips.append(["transfer_end",start+fx[1].size()*2,0.,null,null,0])

func draw_emotes(h):
 for entry in emotes:
  var node=g.player if entry[0]=="-1" else g.track.cast.get(entry[0])
  var transfer=entry.size()>3
  if not transfer and (not is_instance_valid(node) or not node.visible):continue
  var spec=entry[1]
  var frame=floori((elapsed-entry[2])*.5)
  if frame<0 or frame>=spec[2].size():continue
  var center
  if transfer:
   center=g.cam.unproject_position(entry[3])
   var glow=1.-frame/10. if frame<7 else 1.-(frame-7)/25.
   h.skin.glow(center.x,center.y-40,92,Color(1.,1.,1.,glow))
  else:
   var sprite=node.get_child(1)
   center=g.cam.unproject_position(sprite.global_position)
   if spec[1]==0:center.y-=sprite.texture.get_height()*.125*sprite.pixel_size*720./g.cam.size
  for cell in spec[2][frame]:
   var n=int(cell[0])
   var size=192.*cell[3]*.014
   var dst=Rect2(center+Vector2(cell[1],cell[2])*1.4-Vector2.ONE*size*.5,Vector2.ONE*size)
   h.draw_texture_rect_region(transfer_texture if transfer else g.tex(spec[0]),dst,Rect2(n%5*192,n/5*192,192,192),Color(1,1,1,cell[6]/255.))

func reset():
 chatter=-1.
 emotes.clear()
 blocked=false
 stepping.clear()
 poses.clear()
 clips.clear()
 ready.clear()
 elapsed=0.
 barrier=0.
 pan=Vector2.ZERO
 target_pan=pan
 pan_end=0.
 scripted=false

func origins():
 var entry=g.track.db[g.stage]
 return entry[2] if entry.size()>2 else {}

func key(n):
 return str(int(n)) if n!=0 else g.route[g.stage][5].get_slice("/",1)

func pose(id):
 if not poses.has(id):
  if id=="-1":
   var sprite=g.player.get_child(1)
   poses[id]=[int(g.cell)%int(g.m.w),int(g.cell)/int(g.m.w),"",2*(1+int(sprite.frame/4)),0,255,4,false,false]
  else:
   var origin=origins().get(id)
   if origin==null:return []
   poses[id]=origin.duplicate()
   if g.stage>=g.second.initial_stage:poses[id]=g.second.actor_origin(id,poses[id])
   # The stand-in starts on the player, not a tile below her.
   if g.stage==30 and g.map_id==29 and id=="5":
    poses[id][0]=int(g.cell)%int(g.m.w)
    poses[id][1]=int(g.cell)/int(g.m.w)
   if g.stage==14 and id in ["18","19"]:poses[id][1]=39-origin[1]
 return poses[id]

func draw_pose(id,p,point,walking=false):
 var node
 if id=="-1":node=g.player
 elif id.begins_with("party"):
  var i=int(id.substr(5))
  if i>=g.party.size():return
  node=g.party[i]
 else:
  if not g.track.cast.has(id):
   if p[2]=="":return
   node=g.actor(p[2],0)
   g.track.cast[id]=node
   if id=="12" and g.map_id==15 and is_instance_valid(g.events.lever):g.events.lever.get_parent().hide()
  g.track.take_role(id)
  node=g.track.cast[id]
  if node.has_node("Futon"):g.track.leave_bed(node)
  node.visible=p[2]!="" and p[5]>0
 if (g.opening_flight(p[2]) or (p.size()>9 and p[9])) and not walking:
  stepping[id]=[node,int(p[3])/2-1,p[2]]
 else:stepping.erase(id)
 if node.has_meta("motion"):
  var motion=node.get_meta("motion")
  if is_instance_valid(motion):motion.kill()
  node.remove_meta("motion")
 node.position=stage_position(id,point)
 var sprite=node.get_child(1)
 if ((g.map_id==36 and id=="2") or (g.map_id==2 and id=="35")) and p[2]=="c198-Support06.png" and not g.hd.is_empty():
  preload("res://scripts/mirror_hall.gd").crystal(node,true,p[5]/255.,g.map_id==2)
  return
 if node.has_node("Prism"):
  node.get_node("Prism").hide()
  sprite.show()
 if id=="-1" and g.stage==5 and p[2]=="c妹红动作1.png" and int(p[4])==1:
  g.town.dining.sit_player(g)
  return
 if p[2]!="":
  sprite.texture=g.field_sheet(g.media.animation.scene_images.get(p[2],p[2]),true,"%03d/%s/1"%[g.map_id,id])
 sprite.modulate.a=clampf(p[5]/255.,0,1)
 sprite.frame=clampi((int(p[3])/2-1)*4+(g.field_art.people.phase(sprite,elapsed*float(g.media.motion.walk_frame_rate)/fps) if walking else int(p[4])),0,15)
 if not walking and p[2]=="" and sprite.texture.has_meta("walk_name"):
  sprite.texture=g.field_art.people.walk.idle_sheets[sprite.texture.get_meta("walk_name")]
 if walking and sprite.texture.has_meta("walk_name"):
  g.field_art.people.walk.apply(sprite,int(sprite.frame/4),elapsed*float(g.media.motion.walk_frame_rate)/fps*sprite.texture.get_meta("stride_rate"))
 if p[2]!="":
  sprite.frame=g.track.performance_frame(p[2],sprite.frame)
  g.ground_pose(sprite,p[2])
  if p[2]=="c199-Support07.png" and g.map_id in [2,36]:
   preload("res://scripts/mirror_hall.gd").seal(node,not g.hd.is_empty())
   return
  if g.field_art.detail.map_id and not walking:g.field_art.detail.stage_actor(g,node,"%03d/"%g.map_id+id+"/1",p[2])

func stage_position(id,point):
 if g.map_id==36 and g.route[g.stage][5]==g.interlude.DESERT and id in ["1","2"]:
  # Leave room for Mokou's ribbon after her northward step.
  point.z-=2.18
 # Separate the tall HD figures without changing event coordinates or routes.
 if at_home_desk() and id in ["-1","party1"]:
  if g.stage==33:point+=Vector3(-.08,0,1.48)
  else:point=Vector3(12.42 if id=="-1" else 13.42,0,12.98)
 # Keep the second row clear of Mokou in both visits to the mayor.
 if g.stage in [18,21] and g.field_art.detail.map_id==4 and id in ["13","14"]:
  point.z+=.77
 if g.map_id==37 and g.route[g.stage][5]==g.interlude.CAR:
  # The painted ambulance extends past the original bumper.
  if id in ["-1","2"]:point.z+=1.82
  if id=="10":point.z-=.68
 if g.field_art.detail.map_id==44 and g.route[g.stage][5]==g.interlude.SUITE:
  # Both pairs flank the painted tabletop. Keep the authored turn commands.
  if id=="2":point.z+=.94
  if id=="1":point.z+=1.29
  if id=="3":point.z-=.06
 if g.stage>=g.second.initial_stage:
  match g.route[g.stage][5]:
   "059/23/1":
    if id=="28":point.z-=.85
   "065/2/1":
    if id in ["4","6"]:point.z+=.84
   "061/17/1":
    if id=="18":point.z+=.78
    if id=="20":point.z+=.72
   "033/1/2":
    if id=="5":point.z+=.78*clampf(10.5-point.x,0.,1.)
   "044/1/3":
    if id=="3":point.z-=.78
 if g.stage==14 and g.map_id==19 and id in PUPILS:
  point.z+=(PUPILS.find(id)%3-1)*.94
 return point

func at_home_desk():
 # 030/4/1 commands 78–79 end inside the two tiles of the HD desk.
 if g.map_id!=30 or g.field_art.detail.map_id!=30:return false
 var w=int(g.m.w)
 if g.stage==33:return g.ix>=14 and g.cell in [13+12*w,12+11*w]
 return g.mode in ["talk","pick","crossing"] and g.route[g.stage][5] in [g.second.COMPUTER,g.second.COMPUTER_LATE] and g.cell in [12+11*w,12+12*w,13+12*w]

func location(p):
 return Vector3(p[0]+.5,0,p[1]+.5)

func clip(id,at,length,a,b,peak=0):
 clips.append([id,at,length,a.duplicate(),b.duplicate(),peak])

func route(v):
 var id=key(v[0])
 var p=pose(id)
 if p.is_empty():return
 var t=barrier
 if not ready.has(id):draw_pose(id,p,location(p))
 for move in v[1]:
  var op=int(move[0])
  var q=move[1]
  var before=p.duplicate()
  var duration=0.
  var peak=0
  match op:
   0:break
   1,2,3,4,12,13,14:
    var d=Vector2i.ZERO
    if op==14:
     d=Vector2i(int(q[0]),int(q[1]))
     peak=10+roundi(Vector2(d).length())-int(p[6])
     duration=peak*2.
    else:
     var dir=op*2 if op<=4 else int(p[3])
     d=[Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP][dir/2-1]
     if op==13:d=-d
     duration=128./pow(2.,p[6])
    if not p[8] and op!=13 and d!=Vector2i.ZERO:
     p[3]=(6 if d.x>0 else 4) if abs(d.x)>abs(d.y) else (2 if d.y>0 else 8)
    var x=int(p[0])+d.x
    var y=int(p[1])+d.y
    # The cat can reach the south edge before its scripted ten-tile escape.
    var escape_jump=op==14 and g.route[g.stage][5]=="037/37/1" and id=="37"
    if not escape_jump:
     if x<0 or y<0 or x>=g.m.w or y>=g.m.h:continue
     if int(y*g.m.w+x) in g.passages.maps[str(g.map_id)].boxes:continue
    if not v[2] and not p[7] and op!=14:
     clips.append(["gate",t,0.,int(x+y*g.m.w),id,0])
    if v[2] and not p[7] and op!=14:
     var occupied=g.passages.occupancy(g)
     var w=int(g.m.w)
     for moved in poses:
      if moved=="-1":continue
      occupied[0]["Map%03d/%s"%[g.map_id,moved]]=true
      var other=poses[moved]
      if moved!=id and not other[7] and other[2]!="":occupied[1][int(other[0])+int(other[1])*w]=true
     if not g.passages.can_walk(g,int(p[0])+int(p[1])*w,x+y*w,occupied):
      clip(id,t,0.,before,p)
      continue
    p[0]=x
    p[1]=y
    if id=="-1":
     var trail=g.train.trail.duplicate(true)
     g.train.step(g,int(y*g.m.w+x),int(p[3])/2-1,peak)
     for j in range(1,mini(trail.size(),g.party.size())):
      var rec=g.train.trail[j]
      var a=[int(trail[j][0])%int(g.m.w),int(trail[j][0])/int(g.m.w),"",2+int(rec[1])*2,0,255]
      var b=a.duplicate()
      b[0]=int(rec[0])%int(g.m.w)
      b[1]=int(rec[0])/int(g.m.w)
      clip("party"+str(j),t,duration,a,b,rec[2])
   15:
    t+=2*q[0]
    continue
   16,17,18,19:
    if not p[8]:p[3]=(op-15)*2
   29:p[6]=q[0]
   30:continue # Autonomous frequency has no effect on forced movement.
   33,34:
    if p.size()==9:p.append(false)
    p[9]=op==33
   35,36:p[8]=op==35
   37,38:p[7]=op==37
   41:
    p[2]=q[0]
    p[3]=q[2]
    p[4]=q[3]
   42:p[5]=q[0]
   44:
    clips.append(["sound",t,0.,q,[],0])
    continue
  clip(id,t,duration,before,p,peak)
  t+=duration
 # The original exit at x=50 is still in view on the widescreen street.
 # Keep the chase moving at the event speed without extending the dialogue wait.
 if g.route[g.stage][5]=="003/28/1" and id=="29" and p[0]==50:
  var exit_pose=p.duplicate()
  p[0]=41
  clip(id,t,9.*128./pow(2.,p[6]),exit_pose,p)
 # Both routes originally stop on the lower edge of the 4:3 frame.
 if g.stage==30 and g.map_id==29 and ((id=="5" and g.ix==175) or (id=="3" and g.ix in [187,211])):
  while p[1]<50:
   var prior=p.duplicate()
   p[1]+=1
   p[3]=2
   var step_time=128./pow(2.,p[6])
   clip(id,t,step_time,prior,p)
   t+=step_time
  var last=p.duplicate()
  p[5]=0
  clip(id,t,0.,last,p)
 ready[id]=t

func command(code,v):
 match code:
  106:
   barrier+=float(v[0])*2.
  202:
   var id=key(v[0])
   var p=pose(id)
   if p.is_empty():return
   var old=p.duplicate()
   p[0]=v[2]
   p[1]=v[3]
   if v[4]!=0:p[3]=v[4]
   # A teleport issued after a movement route must survive its last frame.
   clip(id,maxf(barrier,ready.get(id,0.)),0.,old,p)
  203:
   barrier=maxf(barrier,pan_end)
   var offset=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP][int(v[0])/2-1]*v[1]
   var duration=128.*v[1]/pow(2.,v[2])
   clips.append(["camera",barrier,duration,target_pan,target_pan+offset,0])
   target_pan+=offset
   pan_end=barrier+duration
   scripted=true
  209:route(v)
  210:
   for end in ready.values():barrier=maxf(end,barrier)

# Some original pages start a step while showing text, without a 210 wait.
# Let the text appear, but don't fast-forward the step on a repeated confirm.
func party_moving():
 for c in clips:
  if c[0]=="-1" and c[2]>0 and (c[3][0]!=c[4][0] or c[3][1]!=c[4][1]):return true
 return false

func waiting():
 return blocked or elapsed<barrier

func sample(fast=false):
 for c in clips:
  if c[1]>elapsed:continue
  var k=clampf((elapsed-c[1])/c[2],0,1) if c[2]>0 else 1.
  if c[0] in ["gate","transfer_end"]:pass
  elif c[0]=="ward_break":g.dojo_fire.crack(g,k,fast)
  elif c[0]=="forest_light":
   g.forest_mask.material.set_shader_parameter("progress",k)
   if k>=1.:g.forest_mask.hide()
  elif c[0]=="forest_audio":
   if not fast:g.effect(c[4][0],c[4][2]/100.,c[4][1]/100.,true)
   g.cues(c[3],true)
  elif c[0]=="party_turn":
   for i in mini(g.party.size(),c[3].size()):g.party[i].get_child(1).frame=c[3][i]
  elif c[0]=="camera":
   pan=c[3].lerp(c[4],k)
  elif c[0]=="expression":
   if not fast:g.effect(c[3][1],c[3][2],c[3][3])
  elif c[0]=="sound":
   if not fast and not g.muted:
    sound.stream=g.content.audio(g.media.animation.route_audio.get(c[3][0],c[3][0]))
    sound.volume_db=linear_to_db(c[3][1]/100.)
    sound.pitch_scale=c[3][2]/100.
    if sound.stream:sound.play()
  else:
   var point=location(c[3]).lerp(location(c[4]),k)
   point.y+=c[5]*c[5]*k*(1.-k)/16.
   draw_pose(c[0],c[4],point,k<1 and c[5]==0)
  if k==1:c[0]=""
 clips=clips.filter(func(c):return c[0]!="")

# The trial uses six event actors. Only their facing changes during BGS 15.
const PUPILS=["7","16","17","9","18","19"]
var chatter=-1.
func chatter_pose(dt):
 if chatter<0.:return
 chatter+=dt
 var quiet=g.ambience!=15 or g.stage!=14 or g.map_id!=19
 for i in PUPILS.size():
  var id=PUPILS[i]
  if not poses.has(id) or not is_instance_valid(g.track.cast.get(id)):continue
  var facing=int(poses[id][3])/2-1
  var t=chatter-[.08,.18,.37,.31,.13,.02][i]
  if not quiet and t>=0.:
   # Each middle pupil alternates between the neighbors above and below.
   var upper=fmod(t,2.6)<1.3
   if i>=3:upper=not upper
   if i%3==1:facing=3 if upper else 0
   elif i%3==0:facing=0
   else:facing=3
  g.track.cast[id].get_child(1).frame=facing*4
 if quiet:chatter=-1.

func tick(dt):
 chatter_pose(dt)
 for entry in stepping.values():
  if is_instance_valid(entry[0]):
   var sprite=entry[0].get_child(1)
   var phase=g.clock*g.media.motion.walk_frame_rate
   if sprite.texture.has_meta("walk_name"):
    g.field_art.people.walk.apply(sprite,entry[1],phase*sprite.texture.get_meta("stride_rate"))
   else:sprite.frame=entry[1]*4+g.field_art.people.phase(sprite,phase)
   if entry[2]!="":g.ground_pose(sprite,entry[2])
 if clips.is_empty() and not waiting() and emotes.is_empty():return
 var next=elapsed+dt*fps
 blocked=false
 for c in clips:
  if c[0]!="gate" or c[1]>next:continue
  var occupied=g.passages.occupancy(g)
  var stop=occupied[1].has(c[3])
  for event in g.passages.maps[str(g.map_id)].cells.get(str(c[3]),[]):
   var p=g.passages.page(event,g.combat.state)
   if p!=null and p.has("door") and not p.through:stop=true
  if stop:
   next=c[1]
   blocked=true
 if blocked:
  elapsed=next
  g.events.tick(dt,false,true)
  return
 elapsed=next
 sample()

func finish():
 emotes.clear()
 blocked=false
 if not clips.is_empty():
  elapsed=1.e9
  sample(true)
 barrier=0.
 elapsed=0.
 pan_end=0.
 ready.clear()

func snapshot():
 return [poses.duplicate(true),target_pan.x,target_pan.y,scripted]

func restore(data):
 if data.size()!=4:return
 poses=data[0].duplicate(true)
 if g.stage>=g.second.initial_stage:g.second.restore_bridge(poses)
 pan=Vector2(data[1],data[2])
 target_pan=pan
 scripted=data[3]
 if g.route[g.stage][5]=="003/28/1" and poses.has("29") and poses["29"][0]==50:poses["29"][0]=41
 # Older saves left the departing actors standing at the edge of the shot.
 if g.stage==30 and g.map_id==29:
  if g.ix>175 and poses.has("5"):poses["5"][5]=0
  if g.ix>(187 if g.combat.state.flags.get("51",0) else 211) and poses.has("3"):poses["3"][5]=0
 for id in poses:draw_pose(id,poses[id],location(poses[id]))
 # Followers are stored in the trail, outside the event pose dictionary.
 if at_home_desk() and g.party.size()>1 and (g.stage!=33 or g.cell==12+11*g.m.w):
  g.player.position=stage_position("-1",g.at(g.cell))
  g.party[1].position=stage_position("party1",g.at(g.cell+1))

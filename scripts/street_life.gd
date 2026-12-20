extends RefCounted
var routes=JSON.parse_string(FileAccess.get_file_as_string("res://assets/patrols.json"))
var encounters=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chapter_patrols.json"))
func _init():
 # Map037/37,38 use random movement at maximum frequency, without contact combat.
 for i in 2:
  encounters["037/%d/1"%(37+i)]={"speed":4+i,"facing":1,"cat":true}

var patrols=[]
var activities=[]

# Register only silent pages. The regular reader supplies localisation,
# facing, dialogue history and playback without changing any event switches.
const SMALL_TALK={
 "003/901/1":[
  ["风铃摊主","听见没有？刚才响的是那只画着金鱼的。",""],
  ["风铃摊主","别的都得等风来。它呀，河面上起一点涟漪就急着开口了。",""]],
 "003/902/1":[
  ["杂货摊主","挑风铃？把耳朵凑近些，轻轻碰一下这张纸条。",""],
  ["杂货摊主","我家那只声音最轻。一到夜里，倒是整条街都听得见。",""]],
 "003/903/1":[
  ["果摊姑娘","您尝尝这瓣橘子。酸不酸？",""],
  ["果摊姑娘","……哎呀，瞧您这表情。那一筐还是留给我自己熬果酱吧。",""]],
 "010/10/1":[
  ["服务员","劳驾让一让，刚出锅的炸带鱼，烫着可不得了！",""],
  ["服务员","咦，刚才喊我加双筷子的是哪桌来着……",""]],
 "019/7/2":[
  ["门徒","嘘，先别出声。师傅听得出谁的脚跟先落地。",""],
  ["门徒","上回我偷偷往后挪了半步，她连头都没回，就叫出了我的名字。",""]],
 "019/9/2":[
  ["门徒","看见地板上那道白印了吗？我头一回练上段，劈偏了。",""],
  ["门徒","那天收了竹刀，我又握了半天的抹布。",""]]
}

func register_dialogue(g):
 for id in SMALL_TALK:
  if not g.data.book.get(id,[]).is_empty():continue
  g.data.book[id]=SMALL_TALK[id]
  g.texts.commands[id]=range(SMALL_TALK[id].size())
  for i in SMALL_TALK[id].size():
   g.hud.skin.targets[g.texts.book_id(id,i)]=id.get_slice("/",1)

func talk_nearby(g,front):
 var nearest=""
 var distance=1.6
 for a in g.npcs:
  if not a[2].visible or g.data.book.get(a[1],[]).is_empty() or g.events.is_eye(a[1]):continue
  var gap=g.at(g.cell).distance_to(g.at(a[0]))
  # The counter occupies a tile between a customer and the stallholder.
  if a[2].has_meta("stall_counter"):
   var counter=a[2].get_meta("stall_counter")
   if front==g.cell-int(g.m.w) and abs(front-counter)<=1:
    nearest=a[1]
    break
  if gap>=1.6:continue
  if a[0]==front:
   nearest=a[1]
   break
  if gap<distance:
   distance=gap
   nearest=a[1]
 if nearest=="":return
 if g.interlude.local_chat(g,nearest):return
 if nearest=="017/2/1":g.events.child()
 else:g.read_event(nearest)

var fixed_pages=JSON.parse_string(FileAccess.get_file_as_string("res://assets/fixed_pages.json"))
var listener
var prior_frame=0
var prior_texture
func release_listener():
 if is_instance_valid(listener) and listener.texture==prior_texture:listener.frame=prior_frame
 listener=null
 prior_texture=null

func face_player(g,event):
 release_listener()
 if event in g.interlude.detail.fixed or event in fixed_pages:return
 var key=event.rsplit("/",true,1)[0]
 for a in g.npcs:
  if not a[2].visible or a[1].rsplit("/",true,1)[0]!=key:continue
  var sprite=a[2].get_child(1)
  var name=g.field_art.people.textures.find_key(sprite.texture)
  if name==null or name in ["c通用-洗衣.png","c钓鱼人.png","c扫地妹抖.png","c剑道馆少女对战.png"]:return
  if sprite.hframes!=4 or sprite.vframes!=4:return
  var diff=g.player.position-a[2].position
  if diff.length_squared()<.001:return
  listener=sprite
  prior_frame=sprite.frame
  prior_texture=sprite.texture
  var row=(1 if diff.x<0 else 2) if abs(diff.x)>abs(diff.z) else (3 if diff.z<0 else 0)
  sprite.frame=4*row
  return

# One step per half tile. Stop animation immediately when the path is blocked.
func advance_walk(node,target,distance,facing):
 var start=node.position
 node.position=start.move_toward(target,distance)
 var tex=node.get_child(1).texture
 var rate=tex.get_meta("stride_rate",1.) if tex else 1.
 var stride=fposmod(node.get_meta("stride",0.)+start.distance_to(node.position)*rate,1.)
 node.set_meta("stride",stride)
 node.get_child(1).frame=4*facing+int(stride*4.)
func bind_patrol(g,a,id):
 patrols=patrols.filter(func(unit):return unit.actor[2]!=a[2])
 var node=a[2]
 if node.has_meta("origin_cell"):
  a[0]=node.get_meta("origin_cell")
  node.position=g.at(a[0])
 var route=encounters.get(id,routes.get(id))
 if route==null:return
 node.set_meta("origin_cell",a[0])
 patrols.append({"actor":a,"key":"Map"+id.rsplit("/",true,1)[0],"route":route,"index":0,"wait":0.,"facing":int(route.get("facing",1))})
func snapshot():
 var result={}
 for unit in patrols:
  var a=unit.actor
  result[a[1]]=[a[0],unit.index,unit.wait,unit.facing]
 return result
func restore(g,records):
 for unit in patrols:
  var a=unit.actor
  var saved=records.get(a[1],[])
  if saved.size()!=4:continue
  var dest=int(saved[0])
  if dest<0 or dest>=g.m.w*g.m.h or dest==g.cell or dest not in g.m.zone and float(dest) not in g.m.zone:continue
  a[0]=dest
  a[2].position=g.at(dest)
  if unit.route.has("commands"):unit.index=posmod(int(saved[1]),unit.route.commands.size())
  unit.wait=maxf(0.,saved[2])
  unit.facing=clampi(int(saved[3]),0,3)
  a[2].get_child(1).frame=4*unit.facing
func patrol_tick(g,dt):
 if dt<=0 or g.mode!="field":return
 for unit in patrols:
  var a=unit.actor
  var sprite=a[2].get_child(1)
  var target=g.at(a[0])
  var speed=g.media.motion.map_fps*pow(2.,unit.route.speed)/128.
  if not a[2].position.is_equal_approx(target):
   advance_walk(a[2],target,dt*speed,unit.facing)
   continue
  sprite.frame=unit.facing*4
  unit.wait-=dt
  if unit.wait>0:continue
  if unit.route.get("encounter",false) or unit.route.get("cat",false):
   if not g.second.active() or g.town.auto or not g.walk.is_empty():continue
   # RGSS 024 move_type_random, frequency 6. Four random directions,
   # one step straight ahead, or one pause.
   unit.wait=1./g.media.motion.map_fps
   var roll=g.events.rng.randi_range(0,5)
   if roll==5:continue
   if roll<4:unit.facing=roll
   var w=int(g.m.w)
   var dest=int(a[0])+[w,-1,1,-w][unit.facing]
   if not g.passages.can_walk(g,a[0],dest,g.passages.occupancy(g)):continue
   if dest==g.cell:
    if not unit.route.get("cat",false) and g.events.grace<=0 and g.delay<=0:
     g.second.start(a[1])
     return
    continue
   if g.train.trail.any(func(row):return row[0]==dest):continue
   var occupants=g.passages.maps[str(g.map_id)].cells.get(str(dest),[])
   if occupants.any(func(e):return not encounters.has(e.key+"/1")):continue
   a[0]=dest
   continue
  var cmd=unit.route.commands[unit.index]
  var op=int(cmd[0])
  if op in [1,2,3,4]:
   unit.facing=op-1
   var w=int(g.m.w)
   var dest=a[0]+[w,-1,1,-w][unit.facing]
   if dest==g.cell or g.train.trail.any(func(row):return row[0]==dest):continue
   if not g.passages.can_walk(g,a[0],dest,g.passages.occupancy(g)):continue
   a[0]=dest
  elif op==15:unit.wait=2.*cmd[1][0]/g.media.motion.map_fps
  elif op in [16,17,18,19]:unit.facing=op-16
  unit.index=(unit.index+1)%unit.route.commands.size()

var ornaments=[]
var swimmers=[]
var meadow=preload("res://scripts/meadow.gd").new()
# Water-only lanes, including room for the projected leap and tail.
# Centre x/z, half-run, lateral drift, period, phase, leap interval and delay.
const POOLS={
 "002/16/1":[2.57,1.03,1.54,.15,9.7,.7,12.7,3.9],
 "002/13/1":[32.45,52.99,3.05,.17,15.4,2.5,10.9,2.7],
 "002/14/1":[36.17,50.95,2.36,.39,11.8,5.7,13.6,6.2],
 "002/15/1":[12.5,53.06,2.79,.18,17.8,.38,14.7,9.1],
 "003/11/1":[28.61,32.46,1.63,.12,12.8,3.7,11.6,4.9],
 "003/12/1":[25.31,1.39,2.47,.22,13.1,.44,15.6,9.4],
 "003/10/1":[29.18,33.22,2.91,.18,16.2,1.27,0.,0.],
 "011/28/1":[5.88,42.62,1.76,.035,9.2,3.3,13.7,5.2],
 "014/6/1":[9.52,1.58,2.34,.23,14.1,4.8,12.3,7.6],
 "166/1/1":[2.2,23.42,1.15,.26,10.5,.15,16.2,8.4]
}

func swim(fish,t):
 var lane=fish.lane
 var phase=t*TAU/lane[4]+lane[5]
 var angle=phase+.11*sin(phase*2.+lane[5])
 var x=lane[0]+lane[2]*sin(angle)
 var z=lane[1]+lane[3]*cos(angle)
 var rise=0.
 if lane[6]>0. and t>=lane[7]:
  var cycle=floori((t-lane[7])/lane[6])
  var offset=.9*sin(cycle*2.17+lane[5])
  var progress=(fposmod(t-lane[7],lane[6])-1.-offset)/(.55+.08*cos(cycle+lane[5]))
  if progress>0. and progress<1.:rise=4.*progress*(1.-progress)*(.45+.14*sin(cycle+lane[5]))
 var node=fish.node
 node.position=Vector3(x,rise,z)
 var sprite=node.get_child(1)
 var row=2 if cos(angle)>0. else 1
 sprite.frame=row*4+posmod(int(t*(5.+lane[5]*.4)+lane[5]),4)
 sprite.modulate.a=.82+rise*.3

var washer
var elapsed=0.
func setup(g):
 ornaments.clear()
 activities.clear()
 swimmers.clear()
 meadow.setup(g)
 washer=null
 elapsed=0.
 var cfg=g.media.visual.street
 for a in g.npcs:
  for e in g.passages.maps[str(g.map_id)].cells.get(str(a[0]),[]):
   var p=g.passages.page(e,g.combat.state)
   if p==null or not p.has("swim") or p.id!=a[1]:continue
   var node=a[2]
   # The carp encounter has a separate land interaction at the dock.
   if p.id=="011/28/1":
    for mob in g.events.field:
     if mob[1].key=="Map011/28/1":
      mob[2].get_child(0).hide()
      mob[2].get_child(1).hide()
   node.get_child(0).hide()
   node.get_child(1).position.y=.08
   node.get_child(1).billboard=BaseMaterial3D.BILLBOARD_DISABLED
   node.get_child(1).rotation.x=-PI/2
   node.get_child(1).pixel_size=.043
   node.get_child(1).modulate=Color(1.15,1.25,1.35,.95)
   swimmers.append({"node":node,"lane":POOLS[p.id]})
  if g.passages.decorations.has(a[1]) or (g.stage==31 and a[1] in ["011/24/1","011/25/1","011/26/1"]):ornaments.append(a)
  if a[1]==cfg.laundry:washer=a[2]
  if g.field_art.detail.map_id and a[1].rsplit("/",true,1)[0] in ["003/13","004/11","019/6"]:
   activities.append(a)
 tick(g,0.)
func tick(g,dt):
 elapsed+=dt
 for unit in g.party:
  idle_pose(unit,elapsed)
 for npc in g.npcs:
  # The cave lights are page sprites, not registered street decorations.
  var lamp=npc[2].get_child(1)
  if lamp.has_meta("cave_flame") and npc[2].visible:
   var offset=lamp.get_meta("cave_flame")
   lamp.frame=int(lamp.frame/4)*4+posmod(int(elapsed*(8.+sin(offset))+offset),4)
  if npc[2].has_meta("story_foe") and npc[1]=="002/33/1":
   npc[2].get_child(1).frame=int(g.clock*g.media.motion.enemy_frame_rate)%4
  if npc[2].visible and npc[2].get_child(1).texture in g.field_art.people.textures.values():
   idle_pose(npc[2],elapsed)
 patrol_tick(g,dt)
 for a in ornaments:
  if g.stage==31 and a[1] in ["011/24/1","011/25/1","011/26/1"] and a[2].visible:
   a[2].get_child(1).frame=int(elapsed*5)%4
  var opts=g.passages.decorations.get(a[1])
  if opts==null or not a[2].visible:continue
  var s=a[2].get_child(1)
  if not opts[5].is_empty():
   var w=int(g.m.w)
   var phase=elapsed*g.media.motion.map_fps*pow(2.,opts[1])/128.
   var cursor=int(phase)%opts[5].size()
   var point=g.at(a[0])
   for j in cursor+1:
    var d=int(opts[5][j])
    point+=[Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD][d-1]*(1. if j<cursor else fposmod(phase,1.))
    point.x=clampf(point.x,.5,w-.5)
    point.z=clampf(point.z,.5,g.m.h-.5)
   a[2].position=point
   s.frame=(int(opts[5][cursor])-1)*4+int(phase*2)%4
  if s.has_meta("torch_phase"):
   var phase=s.get_meta("torch_phase")
   var frames=[0,1,2,1,3,0,1,3,2,1]
   s.frame=int(s.frame/4)*4+frames[posmod(int(elapsed*(8.+.8*sin(phase))+phase),frames.size())]
   continue
  if not opts[0]:continue
  var period=floor(18.-opts[1]*2.)+1.
  if s.has_meta("fire_phase"):
   var phase=s.get_meta("fire_phase")
   s.frame=(phase+int(elapsed*(4.8+.34*phase)))%4
   s.modulate.a=.86+.09*sin(elapsed*6.1+phase*2.)
  else:s.frame=int(s.frame/4)*4+int(elapsed*g.media.motion.map_fps/period)%4
 if g.mode=="field":
  for a in activities:
   if not a[2].visible:continue
   var spr=a[2].get_child(1)
   var name=g.field_art.people.textures.find_key(spr.texture)
   var sequence=[]
   match name:
    "c钓鱼人.png":sequence=[0,0,0,0,0,1,2,3,0,0,0,0,0,0,0,0]
    "c扫地妹抖.png":sequence=[0,1,2,3,3,2,1,0]
    "c剑道馆少女对战.png":
     if not spr.has_meta("pair"):
      var pair=preload("res://scripts/dojo_pair.gd").new()
      pair.attach(a[2],g.field_art.people.sources.watch)
      spr.set_meta("pair",pair)
     spr.get_meta("pair").update_pair(g,a[2],dt)
   if not sequence.is_empty():spr.frame=int(spr.frame/4)*4+sequence[int(elapsed*4.)%sequence.size()]
 else:
  for a in activities:
   var pair=a[2].get_child(1).get_meta("pair",false)
   if pair:pair.clack.stop()
 for fish in swimmers:swim(fish,elapsed)
 meadow.tick(g,elapsed)
 var cfg=g.media.visual.street
 if is_instance_valid(washer) and washer.visible:
  var spr=washer.get_child(1)
  spr.frame=int(cfg.frames[int(elapsed*cfg.fps)%cfg.frames.size()])

func idle_pose(node,t):
 var sprite=node.get_child(1)
 if sprite.billboard==BaseMaterial3D.BILLBOARD_DISABLED:return
 var phase=float(node.get_instance_id()%997)*.073
 var stationary=node.get_meta("last_idle",node.position).is_equal_approx(node.position)
 node.set_meta("last_idle",node.position)
 var rise=.006*(1.-cos(t*(1.86+.2*sin(phase))+phase)) if stationary and sprite.frame%4==0 else 0.
 sprite.scale.y=1.+rise
 sprite.offset.y=rise*21.

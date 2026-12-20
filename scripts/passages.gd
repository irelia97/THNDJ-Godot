extends RefCounted
var maps=JSON.parse_string(FileAccess.get_file_as_string("res://assets/passages.json"))
# Map 029, south bridge. Both lanes connect to the banks. Keep the
# outside rails closed to the river, with a grass landing on the east.
const SOUTH_LANDING=67*60+44
func south_bridge(world):
 var floor_map=maps["29"]
 var island=world["29"] if world!=null else null
 floor_map.terrain[SOUTH_LANDING]=0
 floor_map.masks[SOUTH_LANDING]=1
 for k in range(SOUTH_LANDING-3,SOUTH_LANDING):
  floor_map.masks[k-60]=8
  floor_map.masks[k]=1
 if island==null:return
 for k in range(SOUTH_LANDING-3,SOUTH_LANDING+1):
  if not island.zone.has(float(k)):island.zone.append(float(k))
  for neighbor in [k-1,k+1,k-60]:
   if not island.edges[k].has(float(neighbor)):island.edges[k].append(float(neighbor))
   if not island.edges[neighbor].has(float(k)):island.edges[neighbor].append(float(k))

func _init(world=null):
 south_bridge(world)
 # Map011: a lone 420 tile interrupts continuous stone below a wall torch.
 var tile=37*35+14
 maps["11"].masks[tile]=0
 if world!=null:
  var sewer=world["11"]
  sewer.zone.append(float(tile))
  for dest in [tile-1,tile+1,tile+35]:
   sewer.edges[tile].append(float(dest))
   sewer.edges[dest].append(float(tile))
 normalize_boxes()

# Empty RMXP tiles can inherit a zero passage mask. Close only verified
# background runs, leaving authored doorways, ladders and bridge lanes intact.
var void_cells={}
func seal_background(world,hd):
 var runs={
  "29":[[37,50,50],[38,50,54],[39,50,55],[40,50,56],[45,50,58],[55,45,45],[59,53,59],[60,54,59]],
  "65":[], "72":[]
 }
 for y in range(41,45):runs["29"].append([y,50,57])
 for y in range(46,59):runs["29"].append([y,50,59])
 for y in range(61,75):runs["29"].append([y,55,59])
 for id in ["65","72"]:
  for y in 23:runs[id].append([y,21,21])
 if hd:
  runs["43"]=[[13,4,13],[14,15,19],[18,6,13],[22,18,20]]
  runs["44"]=[[9,2,6],[9,11,15],[16,7,10],[18,2,6],[18,11,15]]
 for id in runs:
  var floor_map=maps[id]
  var area=world[id]
  var blocked={}
  for run in runs[id]:
   for x in range(run[1],run[2]+1):
    var k=int(area.w)*run[0]+x
    if floor_map.cells.has(str(k)):continue
    blocked[k]=true
    floor_map.masks[k]=15
    for j in area.edges[k]:area.edges[int(j)].erase(float(k))
    area.edges[k]=[]
  area.zone=area.zone.filter(func(k):return not blocked.has(int(k)))
  void_cells[int(id)]=blocked

func normalize_boxes():
 # JSON numeric arrays arrive as floats, but cell lookups use integer keys.
 for map in maps.values():map.boxes=map.boxes.map(func(k):return int(k))

func page(event,s):
 for i in range(event.pages.size()-1,-1,-1):
  var p=event.pages[i]
  if p.flags.any(func(id):return not s.get("flags",{}).get(id,0)):continue
  if p.variable!="" and s.get("variables",{}).get(p.variable,0)<p.minimum:continue
  if p.local!="" and not s.get("self_switches",{}).get(p.local,0):continue
  return p
 return null

func allows(map,k,bit,s,entering,mobile,planning=false):
 if entering and int(k) in map.get("boxes",[]):return false
 var ground=false
 for event in map.cells.get(str(k),[]):
  var key="Map"+event.key
  if s.get("erased2",{}).has(event.key+"/1"):continue
  if mobile.has(key) or s.get("cleared",{}).has(key+"/1"):continue
  var p=page(event,s)
  if p==null or p.through:continue
  if planning and p.has("door"):continue
  # Hidden cast placeholders have no physical body. Preserve tile masks,
  # transfer conditions and invisible gate/door mechanisms.
  if entering and p.solid and not (p.graphic[3]==0 and p.graphic[0] in ["辉夜","妹红","八云紫","幽幽子","幽幽子动作","S娘"]):return false
  if not ground:
   if int(p.mask)&bit:return false
   ground=p.ground
 return ground or not (int(map.masks[k])&bit)

func mobile_page(g,obj):
 var k=int(obj[1].x+obj[1].y*g.m.w)
 for event in maps[str(g.map_id)].cells.get(str(k),[]):
  if obj[1].key.get_slice("/",1)==event.key.get_slice("/",1):
   return page(event,g.combat.state)
 return null

func rim(g,k):
 if void_cells.has(g.map_id) and void_cells[g.map_id].has(int(k)):return true
 if g.interlude.detail.rooms.has(str(g.map_id)):
  var kinds=g.interlude.detail.rooms[str(g.map_id)].kinds
  if k<0 or k>=kinds.size() or int(kinds[int(k)]) not in [1,3]:return true
 if g.field_art.solids.has(int(k)):return true
 if g.map_id==12:
  if int(k)/20>=13 and int(k)%20!=9:return true
  if int(k) in [169,189]:return g.combat.state.variables.get("25",0)<8
 return int(k) in maps[str(g.map_id)].boxes
func attempt(g,dx,dy):
 var sprite=g.player.get_child(1)
 var row=2 if dx>0 else 1 if dx<0 else 0 if dy>0 else 3
 sprite.frame=row*4+sprite.frame%4
 var w=int(g.m.w)
 var x=int(g.cell)%w+dx
 var dest=int(g.cell)+dx+dy*w
 var map=maps[str(g.map_id)]
 if dy==1 and g.town.vendor>=0 and g.town.exits[0][0]==g.cell:
  if g.mode=="field":g.town.through(0)
  return g.cell
 if x<0 or x>=w or dest<0 or dest>=map.masks.size() or rim(g,dest):return g.cell
 var bit=1<<row
 var mobile={}
 var blocked=false
 for unit in g.street.patrols:
  mobile[unit.key]=true
  if unit.actor[0]==dest:
   if unit.route.get("encounter",false) and g.events.grace<=0 and g.mode=="field":g.second.start(unit.actor[1])
   return g.cell
 for obj in g.events.field:
  mobile[obj[1].key.rsplit("/",true,1)[0]]=true
  if obj[0]!=dest or not obj[2].visible:continue
  var p=mobile_page(g,obj)
  if p==null or p.through or not p.solid:continue
  blocked=true
  if int(p.trigger) in [1,2] and g.events.grace<=0 and g.mode=="field":
   g.events.challenge(obj)
   return g.cell
 var s=g.combat.state
 if blocked or not allows(map,g.cell,bit,s,false,mobile) or not allows(map,dest,8>>row,s,true,mobile):
  if not blocked:contact(g,dest,true)
  return g.cell
 return dest

# Pure navigation query. Never turn the player or trigger a fight while searching.
func occupancy(g):
 var mobile={}
 var blocked={}
 for unit in g.street.patrols:
  mobile[unit.key]=true
  blocked[int(unit.actor[0])]=true
 for obj in g.events.field:
  mobile[obj[1].key.rsplit("/",true,1)[0]]=true
  if not obj[2].visible:continue
  var p=mobile_page(g,obj)
  if p!=null and p.solid and not p.through:blocked[int(obj[0])]=true
 return [mobile,blocked]
func can_walk(g,from,dest,occupied):
 var map=maps[str(g.map_id)]
 if dest<0 or dest>=map.masks.size() or occupied[1].has(dest) or rim(g,dest):return false
 var w=int(g.m.w)
 var delta=dest-from
 if abs(delta)==1 and int(dest)/w!=int(from)/w:return false
 var row=[w,-1,1,-w].find(delta)
 if row<0:return false
 var s=g.combat.state
 # The manual bridge touch runs the original three steps. Guided travel queues them.
 if bridge_step(g,from,dest):return true
 return allows(map,from,1<<row,s,false,occupied[0],true) and allows(map,dest,8>>row,s,true,occupied[0],true)

func bridge_step(g,origin,dest):
 return g.map_id==12 and g.combat.state.variables.get("25",0)>=8 and abs(origin-dest)==20 and mini(origin,dest) in [149,169,189]

func door(g,dest,open_only=false):
 var s=g.combat.state
 for event in maps[str(g.map_id)].cells.get(str(dest),[]):
  var p=page(event,s)
  if p==null or not p.has("door"):continue
  if open_only and p.through:return false
  if not s.has("self_switches"):s.self_switches={}
  s.self_switches[p.door]=0 if p.through else 1
  if g.map_id==30 and p.graphic[0]=="室江镇 门":
   g.effect("curtain_lift",.84 if p.through else 1.,.85 if p.through else 1.)
  elif not p.through and p.graphic[0]=="室江镇 门":g.effect("curtain_lift")
  refresh(g)
  if p.through:
   g.notice=g.texts.ui("door_closed")
   g.until=g.clock+1
  elif g.notice==g.texts.ui("door_closed"):g.until=0
  return true
 return false

var decorations=JSON.parse_string(FileAccess.get_file_as_string("res://assets/decor.json"))
var images=JSON.parse_string(FileAccess.get_file_as_string("res://assets/page_images.json"))
var pending=-1
var touch_origin=-1
var manual=true
var tail=[]
var active=false
func clear():
 touch_origin=-1
 pending=-1
 manual=true
 tail=[]
 active=false

func refresh(g):
 var s=g.combat.state
 for a in g.npcs:
  var origin=a[2].get_meta("origin_cell",a[0])
  for e in maps[str(g.map_id)].cells.get(str(origin),[]):
   if e.key!=a[1].rsplit("/",true,1)[0]:continue
   var p=page(e,s)
   if p!=null and s.get("erased2",{}).has(p.id):p=null
   var id=p.id if p!=null else ""
   var node=a[2]
   if node.has_meta("story_foe") and (id!=node.get_meta("story_foe") or s.cleared.has(str(g.stage))):
    node.hide()
    node.set_meta("page","")
    continue
   if node.get_meta("page","?")==id:continue
   node.set_meta("page",id)
   g.street.bind_patrol(g,a,id)
   node.hide()
   if p==null:continue
   a[1]=id
   var v=p.graphic
   var file={"幽幽子":"c幽幽子.png","幽幽子动作":"c幽幽子动作.png"}.get(v[0],images.get(v[0],"c史莱姆.png" if v[0]=="史莱姆" else ""))
   if node.has_meta("story_foe"):file="c"+v[0]+".png"
   if file=="" or v[3]==0:continue
   if g.field_art.detail.map_id==37 and file in ["c170-Door01.png","c274-Door05.png","c汽车.png"] and not "--scenery-baseline" in OS.get_cmdline_user_args():continue
   var sprite=node.get_child(1)
   if sprite.hframes!=4:
    sprite.hframes=4
    sprite.vframes=4
   sprite.texture=g.field_sheet(g.media.animation.scene_images.get(file,file),false,id)
   if g.field_art.people.textures.has(file):sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   sprite.position.y=sprite.texture.get_height()*.0051
   var vendor=g.town.db.vendors.get(str(g.map_id))
   if vendor!=null and a[0]==vendor[0]+vendor[1]*g.m.w:
    # Recede along the camera ray so the priority-1 countertop masks the lower body.
    sprite.position-=Vector3(0,1,.6)*.48
    node.get_child(0).hide()
   sprite.modulate.a=v[3]/255.
   sprite.frame=(int(v[1])/2-1)*4+int(v[2])
   if decorations.has(id):
    var opts=decorations[id]
    node.get_child(0).hide()
    sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
    sprite.rotation.x=-PI/2
    sprite.pixel_size=.045 if sprite.has_node("ShopType") else 1./32.
    # Doors lie on the facade, behind every sprite on the pavement.
    var depth=3.9 if opts[2] else 1.15
    if file in ["c古代素材事件图 (3).png","c274-Door05.png","c隙间门.png"] or p.has("door") or g.cut.doors.pages.has(id):depth=.12
    sprite.position=Vector3(0,0,(1.-sprite.texture.get_height()/128.)*.5)+Vector3(0,1,.6)*depth
    sprite.modulate.a=opts[4]/255.
    sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED if opts[3]==1 else SpriteBase3D.ALPHA_CUT_DISCARD
    if opts[3]==2:
     # Subtractive footprints sit just above the paving.
     sprite.position=Vector3(0,1,.6)*.045
     sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
    if opts[3] in [1,2] or (g.field_art.detail.map_id and int(opts[3])==2):
     var light=StandardMaterial3D.new()
     light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
     light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
     light.blend_mode=BaseMaterial3D.BLEND_MODE_ADD if opts[3]==1 else BaseMaterial3D.BLEND_MODE_SUB
     light.albedo_texture=sprite.texture
     light.albedo_color=Color(.80,1.15,.32,opts[4]/255.) if opts[3]==1 else Color.WHITE
     light.cull_mode=BaseMaterial3D.CULL_DISABLED
     sprite.material_override=light
   if g.field_art.detail.map_id:
    g.field_art.detail.stage_actor(g,node,id,file)
   if g.field_art.detail.map_id==10:g.town.dining.guest(g,node,id,file)
   if id=="037/35/1":
    node.get_child(0).hide()
    sprite.material_override=ShaderMaterial.new()
    sprite.material_override.shader=preload("res://shaders/glass_pickup.gdshader")
    sprite.position=Vector3(0,.39,0)
    sprite.pixel_size=1.35/(sprite.texture.get_width()/4.)
   if file=="c199-Support07.png" and g.map_id in [2,36]:
    preload("res://scripts/mirror_hall.gd").seal(node,not g.hd.is_empty())
   if file=="c198-Support06.png" and g.map_id in [2,36] and not g.hd.is_empty():
    preload("res://scripts/mirror_hall.gd").crystal(node,true,sprite.modulate.a,g.map_id==2)
   if g.field_art.detail.map_id==32:
    if file=="c水晶.png":
     preload("res://scripts/mirror_hall.gd").crystal(node,false,sprite.modulate.a)
    elif file=="c镜中世界.png" and v[2]==0 and int(v[1]) in [2,4,6]:
     node.get_child(0).hide()
     sprite.frame=0
     sprite.hframes=3
     sprite.vframes=2
     sprite.texture=preload("res://scripts/mirror_hall.gd").desert(g.field_art) if v[1]==6 else g.field_art.picture("hall_relics")
     if v[1]==6:
      sprite.hframes=1
      sprite.vframes=1
     sprite.frame=1 if v[1]==4 else 0
     sprite.pixel_size=.00515
     sprite.position=Vector3(0,0,-.95)+Vector3(0,1,.6)*.25
     sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
     sprite.rotation.x=-PI/2
     sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
   if file=="c牌子.png" and g.field_art.detail.map_id==29:
    if not sprite.has_node("Destination"):g.field_art.detail.road_label(sprite,g.hud.font)
    g.field_art.detail.refresh_road(sprite,sprite.get_node("Destination"))
   node.show()

func execute(g,id,steps):
 for i in steps.size():
  var v=steps[i][1]
  match int(steps[i][0]):
   121:
    for n in range(int(v[0]),int(v[1])+1):g.combat.state.flags[str(n)]=1-int(v[2])
   117:
    if v[0]==41:
     g.train.face_leader(g)
   209,210:g.actions.command(int(steps[i][0]),v)
   101:
    tail=steps.slice(i+1)
    g.read_event(id)
    return

func complete(g):
 execute(g,"",tail)
 g.actions.finish()
 g.actions.reset()
 var moved=touch_origin>=0 and touch_origin!=g.cell
 clear()
 g.mode="field"
 refresh(g)
 # A forced route may land directly on another touch event (011/15 -> 011/23).
 # Consume this landing before held movement can replace the destination.
 if moved:
  g.delay=0.
  pending=g.cell
  manual=true

func contact(g,k,front=false):
 if g.mode!="field" or active:return false
 for e in maps[str(g.map_id)].cells.get(str(k),[]):
  var p=page(e,g.combat.state)
  if p==null or int(p.trigger) not in [1,2]:continue
  var over=(not p.solid or p.through) and int(maps[str(g.map_id)].masks[k])!=15
  if over==front:continue
  if g.second.interact(k):return true
  if (p.id==g.route[g.stage][5] or (g.stage==13 and p.id in ["005/7/1","005/8/1"])) and g.stage!=40:
   g.walk=[]
   g.town.auto=false
   g.advance()
   return true
  if p.id=="015/11/1" and g.stage==9:return g.begin_side(p.id)
  if p.has("transfer"):
   for j in g.town.exits.size():
    var row=g.town.exits[j][1]
    if int(row[0]+row[1]*g.m.w)!=k or row[2]!=p.transfer[0]:continue
    for v in p.get("switches",[]):
     for n in range(int(v[0]),int(v[1])+1):g.combat.state.flags[str(n)]=1-int(v[2])
    var facing=int(g.player.get_child(1).frame/4)
    g.town.through(j,int(p.transfer[3])/2-1 if p.transfer[3]!=0 else facing)
    return true
  if not p.has("touch") or p.touch.is_empty():continue
  if p.touch.any(func(op):return op[0]==101) and not g.data.book.has(p.id):continue
  active=true
  touch_origin=g.cell
  g.walk=[]
  g.town.auto=false
  g.actions.reset()
  execute(g,p.id,p.touch)
  if g.mode=="field":g.mode="crossing"
  return true
 return false


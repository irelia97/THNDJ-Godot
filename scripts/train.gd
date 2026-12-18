extends RefCounted
var trail=[]
var speed=5.
# Rotate field art only. Party nodes, path history and battle indices stay fixed.
var outfits=[]
var shown=0
func leader_count(g):
 if g.party.size()<2 or outfits.is_empty() or not g.player.visible:return 0
 if g.combat.state.get("flags",{}).get("20",0):return 0
 if g.stage==0 and g.combat.state.get("actor_graphics",{}).get("2",["default"])[0]=="":return 0
 return mini(g.party.size(),g.combat.members().size())

func sync_leader(g):
 if g.party.is_empty() or outfits.is_empty():return
 var choice=int(g.combat.state.get("field_leader",0))
 if choice==0 and shown==0:return
 var field_view=g.mode in ["field","pause","panel","bag","systems","read","shop"]
 if g.mode=="crossing":field_view=g.cut.resume in ["field","read","shop"] or g.passages.active
 if not field_view or choice<0 or choice>=leader_count(g):choice=0
 if choice==shown:return
 shown=choice
 for i in g.party.size():
  var sprite=g.party[i].get_child(1)
  var file=outfits[(i+shown)%g.party.size()]
  sprite.texture=g.field_sheet(file)
  g.ground_pose(sprite,file)

func cycle_leader(g):
 var count=leader_count(g)
 if count<2:return
 g.combat.state.field_leader=(shown+1)%count
 sync_leader(g)
 var id=str(g.combat.members()[shown])
 g.notice="领队  "+g.texts.text("hero/"+id,g.combat.db.heroes[id].name)
 g.until=g.clock+1.3
 g.effect("cursor_se")
 g.hud.queue_redraw()

func reset(g):
 trail=[]
 for unit in g.party:
  unit.position=g.at(g.cell)
  unit.set_meta("walk_phase",0.)
  trail.append([g.cell,int(unit.get_child(1).frame/4),0])
 visibility(g)
 for unit in g.party:door_mask(g,unit)

func door_mask(g,unit):
 var pos=unit.position
 var row=floori(pos.z)
 var col=floori(pos.x)
 var hidden=false
 var map=g.passages.maps[str(g.map_id)]
 for y in [row,row+1]:
  for e in map.cells.get(str(y*int(g.m.w)+col),[]):
   var p=g.passages.page(e,g.combat.state)
   if p!=null and p.has("door") and p.through and pos.z>=y-1. and pos.z<y+1.:
    hidden=true
 for part in unit.get_children():
  if part is Sprite3D:part.visible=not hidden and part not in g.town.dining.hidden

func visibility(g):
 sync_leader(g)
 var hidden=g.combat.state.get("flags",{}).get("20",0)==1
 var occupied={}
 if g.player.visible:occupied[g.cell]=true
 for j in range(1,g.party.size()):
  var graphic=g.combat.state.get("actor_graphics",{}).get(str(j+1),["default"])
  var k=trail[j][0]
  g.party[j].visible=not hidden and (g.stage!=0 or graphic[0]!="") and not occupied.has(k)
  if g.party[j].visible:occupied[k]=true

# Script 148 queues successful movements, including those made while hidden.
func step(g,dest,row,jump=0):
 if trail.size()!=g.party.size() or trail[0][0]!=g.cell:reset(g)
 trail.push_front([dest,row,jump])
 trail.pop_back()
 g.cell=dest

func tick(g,dt):
 if trail.size()!=g.party.size() or trail.is_empty() or trail[0][0]!=g.cell:reset(g)
 visibility(g)
 for i in g.party.size():
  var unit=g.party[i]
  var target=g.at(trail[i][0])
  var before=unit.position
  unit.position=before.move_toward(target,dt*speed)
  var moved=unit.position.distance_to(before)
  door_mask(g,unit)
  var sprite=unit.get_child(1)
  if moved>0.00001:
   var progress=unit.get_meta("walk_phase",0.)+moved*g.media.motion.walk_frame_rate/speed*sprite.texture.get_meta("stride_rate",1.)
   unit.set_meta("walk_phase",fposmod(progress,4.))
   unit.set_meta("stop_time",g.clock+.04)
   g.field_art.people.walk.apply(sprite,int(trail[i][1]),progress)
  elif g.clock>=unit.get_meta("stop_time",0.):
   # Bring the trailing foot in before going back to the standing atlas.
   var phase=unit.get_meta("walk_phase",0.)
   var neutral=roundf(phase*.5)*2.
   phase=move_toward(phase,neutral,dt*7.)
   unit.set_meta("walk_phase",fposmod(phase,4.))
   g.field_art.people.walk.apply(sprite,int(sprite.frame/4),-1. if phase==neutral else phase)

func restore(g,rows):
 reset(g)
 if rows.size()!=g.party.size() or rows[0][0]!=g.cell:return
 for rec in rows:
  if rec[0]<0 or rec[0]>=g.m.w*g.m.h or g.passages.rim(g,rec[0]):return
 trail=rows.duplicate(true)
 visibility(g)
 for j in range(1,rows.size()):
  g.party[j].position=g.at(rows[j][0])
  door_mask(g,g.party[j])
  g.party[j].get_child(1).frame=int(rows[j][1])*4

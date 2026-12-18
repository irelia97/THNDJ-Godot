extends RefCounted

const DIR="res://art/field/"
var metadata={}
var grove=preload("res://scripts/field_trees.gd").new()
var people=preload("res://scripts/field_people.gd").new()
var detail=preload("res://scripts/field_detail.gd").new()
var town_art=preload("res://scripts/field_town.gd").new()
var images={}
var cells=[]
var solids={}
var flowers=[]

# Cell centres within solid bases only. Roof, sign and entrance events retain
# their original passability and can still be approached from the front.
func footprint(left,top,right,bottom):
 for y in range(ceili(top-.5),floori(bottom-.5)+1):
  for x in range(ceili(left-.5),floori(right-.5)+1):
   if x>=0 and x<detail.width and y>=0 and x+y*detail.width<cells.size():
    solids[x+y*detail.width]=true

func collision(id):
 # Full three-tile service counter, including its open leftmost source tile.
 if id==10:footprint(6,8,9,9)
 for item in GARDENS.get(id,[]):
  var x=item[1]
  var y=item[2]
  match item[0]:
   0:footprint(x-1.94,y-1.98,x+1.94,y)
   1:footprint(x-1.1,y-1.62,x+1.1,y)
   2:footprint(x-.72,y-1.1,x+.72,y)
   3:footprint(x-.92,y-1.08,x+.92,y)
 for rec in town_art.placements:
  if rec[0]=="houses":
   # Keep the pavement clear up to the wall. The eaves project above it.
   var base=rec[3]+rec[5]
   footprint(rec[2],base-3,rec[2]+rec[4],base)
   continue
  if rec[0]!="market":continue
  var x=rec[2]
  var y=rec[3]+rec[5]
  if rec[1]==3:footprint(x,y-2,x+2,y)
  elif rec[1] in [0,1]:footprint(x,y-1,x+rec[4],y)
 for obj in detail.props:
  var p=obj[2]
  if id==3 and ((obj[0]=="goods" and obj[1] in [3,4]) or (obj[0]=="wares" and obj[1]==9)):
   footprint(p.x-.47,p.y-.98,p.x+.47,p.y)
  if obj[0]=="market" and obj[1]==3:footprint(p.x-1,p.y-2,p.x+1,p.y)
  if obj[0]=="edo" and obj[1]==15:footprint(p.x-1.1,p.y-1.1,p.x+1.1,p.y)
  if obj[0]=="edo" and obj[1] in [10,11]:footprint(p.x-.6,p.y-1.1,p.x+.6,p.y)

var outdoor=false
var batches={}
var materials={}
var rng=RandomNumberGenerator.new()

# Sheet index, world-space foot, width and height. Decorative only.
const GARDENS={
 2:[
  [0,10.2,25.35,5.2,4.5],
  [1,23.8,33.85,2.8,2.4],
  [2,11.4,34.8,2.65,2.9],
  [2,21.4,39.1,2.4,2.75],
  [1,31.7,44.1,2.45,2.15],
  [3,8.3,52.6,2.6,1.95],
  [3,37.8,49.25,2.85,2.2],
  [3,2.1,3.0,2.7,2.1],
  [2,31.45,12.1,2.35,2.65]],
 3:[[1,30.5,21.1,2.2,2.1],[2,20.,28.6,2.45,2.85],[3,26.,32.4,1.95,1.5]]
}

func dress(id):
 for item in GARDENS.get(id,[]):
  var p=Vector2(item[1],item[2])
  var w=item[3]
  var h=item[4]
  quad("shadow",0,p+Vector2(.16,.04),w*1.06,h*.45,.78)
  quad("garden",item[0],p,w,h)
  if item[0]==0:
   for j in 5:
    plant(15,p+Vector2(j*.65-1.35,.22+sin(j)*.23),.68)
   for j in [-1,1]:
    plant(4,p+Vector2(j*2.21,-.12),1.24)
    plant(1,p+Vector2(j*1.96,.02),.73)

func prepare(g):
 solids.clear()
 flowers.clear()
 cells=[]
 town_art.prepare(0,0,cells)
 detail.prepare(0,0,cells)
 batches.clear()
 materials.clear()
 outdoor=false
 if g.hd.is_empty() or "--classic-field" in OS.get_cmdline_user_args() or g.map_id==9:return
 if metadata.is_empty():metadata=JSON.parse_string(FileAccess.get_file_as_string(DIR+"layout.json"))
 cells=metadata.get(str(g.map_id),{}).get("layers",[])
 assert(cells.size()==int(g.m.w*g.m.h))
 town_art.prepare(g.map_id,int(g.m.w),cells)
 detail.prepare(g.map_id,int(g.m.w),cells)
 collision(g.map_id)
 for gate in g.town.db.links.get(str(g.map_id),[]):
  solids.erase(int(gate[0]+gate[1]*g.m.w))
  solids.erase(int(gate[0]+(gate[1]+1)*g.m.w))
 outdoor=g.map_id in [2,3,5]
 rng.seed=g.map_id*10007

func replaced(a):
 if detail.replace_tile(a):return true
 if town_art.river and (a in town_art.RIVER_TILES or a==718):return true
 return outdoor and (a in [403,404,405,411,412,413,419,420,421,427,428,429,432,440] or (a>=600 and a<=663))

# Rebuild baked trunk and post tiles as well as the usual foreground.
func overlay(k):
 if not outdoor:return false
 var row=cells[k]
 if int(row[0]) not in [384,387,288]:return false
 for i in [1,2]:
  if row[i] and row[i]<384:return false
 return (row[1]!=0 and not replaced(int(row[1]))) or (row[2]!=0 and not replaced(int(row[2])))

func tiles(original):
 if not outdoor:return original
 var result=original.duplicate()
 var seen={}
 for rec in original:seen[int(rec[0])]=true
 for k in cells.size():
  if seen.has(k):continue
  var layers=[]
  var redraw=overlay(k)
  for a in cells[k]:
   if replaced(int(a)) or a in [385,386,393,394]:redraw=true
   if a:layers.append([int(a),0])
  if redraw:result.append([k,layers])
 return result

func picture(key):
 if not images.has(key):
  var im=Image.load_from_file(DIR+key+".png")
  im.generate_mipmaps()
  images[key]=ImageTexture.create_from_image(im)
 return images[key]

# All vertices on an upright object share the foot's camera depth.
func batch(key):
 if not batches.has(key):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  batches[key]=st
 return batches[key]

func quad(key,idx,foot,w,h,strength=1.,depth_bias=.86,hue=-1.,entrance=-1):
 var shade=hue if hue>=0. else rng.randf()
 if key=="trees" and hue<0.:
  grove.grow(self,foot,w,h)
  return
 var mesh=batch(key)
 var corners=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]
 # Keep the door surface behind animated event sprites. Only the roof
 # needs to extend toward the camera to occlude people on the back lane.
 var vertices=corners
 if key=="houses":
  vertices=[]
  for half in 2:
   for point in corners:vertices.append(Vector2(point.x,(point.y+half)*.5))
 for uv in vertices:
  var rise=h*(1.-uv.y)
  var pt=Vector3(foot.x+(uv.x-.5)*w,.012,foot.y-rise)
  if (strength<.2 and key!="shadow") or key in ["houses","dojo"] or key=="market" and idx>=2 or key=="river" and idx<=1 or key=="goods" and idx==2 and foot.x<37:
   var depth=.045
   if key=="depths":depth+=.005*idx+.0006*foot.x
   if key=="river" and idx==1:depth=.22
   if key=="houses":
    # The market and neighbouring house share a strip at x=43.
    # Separate their planes along the camera ray, keeping projected pixels fixed.
    if idx==3:depth+=.18
    depth+=2.75*maxf(0.,1.-2.*uv.y)
   pt+=Vector3(0,1,.6)*depth
  elif key!="shadow":
   var bias=depth_bias
   if key in ["goods","wares","rooms","edo"]:bias=.48
   if key=="wares" and idx==7:bias=.6
   if key=="goods" and idx==5:bias=.63
   pt+=Vector3(0,1,.6)*((bias+.6*rise)/1.36)
  # Store projected width / height for uniform facade scaling.
  mesh.set_color(Color(idx/16.,shade,w*sqrt(1.36)/(h*4.) if key=="houses" else strength,(entrance+1)/8. if key in ["houses","dojo"] else 1.))
  mesh.set_uv(uv)
  mesh.add_vertex(pt)

func plant(idx,pt,size):
 if detail.map_id==2 and Rect2(4.25,9.05,3.25,4.35).has_point(pt):
  rng.randf()
  rng.randf()
  return
 if detail.map_id==2 and idx in [0,1,2,3,4,5] and pt.x>1.5 and pt.x<38.5 and pt.y>2. and pt.y<50.:flowers.append(pt)
 quad("shadow",0,pt+Vector2(.06,.09)*size,size,.36*size,.49)
 quad("flora",idx,pt+Vector2(0,.12*size),size,size*.94)

func landscape(row,p,height):
 if 428. in row or 404. in row and p.y+3.>height:
  var foot=p+Vector2(0,3. if 428. not in row else 0.)
  if detail.map_id==2 and foot==Vector2(4.5,9.5):foot+=Vector2(-.6,-.87)
  if detail.map_id==3 and foot==Vector2(34.5,7.5):foot.x-=.36
  var scale=rng.randf_range(.91,1.22)
  quad("shadow",1,foot+Vector2(.5,.68),3.9*scale,2.15*scale,.52)
  quad("shadow",0,foot+Vector2(0,.36),1.95,.79,.79)
  quad("trees",rng.randi_range(0,3),foot+Vector2(0,.45),3.46*scale,4.26*scale)
  for i in rng.randi_range(1,3):
   var sprig=[4,5,8,11,12,13,14][rng.randi_range(0,6)]
   var dx=rng.randf_range(-.83,.83)
   plant(sprig,foot+Vector2(signf(dx)*(.55+.45*absf(dx)),rng.randf_range(.32,.61)),rng.randf_range(.36,.74))
 if 600. in row:
  var center=p+Vector2(3.5,7.4)
  for side in [-1,1]:
   var post=center.x+side*1.84
   footprint(post-.46,center.y-1.,post+.46,center.y)
  quad("shadow",0,center+Vector2(.35,.73),8.7,4.4,.8)
  quad("pavilion",0,center,8.,8.)
 if 440. in row:
  plant(7,p+Vector2(0,.21),rng.randf_range(1.18,1.6))
  plant(0,p+Vector2(-.39,.3),.54)
 if int(row[0]) in [385,386,393,394] and surface(detail.map_id,row)==1:plant(15,p,.76)
 if row==[384.,0.,0.] and rng.randf()<.055:
  var size=rng.randf_range(.72,1.16)
  plant([4,5,8,9,11][rng.randi_range(0,4)],p,size)
  for i in 4:
   plant([0,2,12,13][i],p+Vector2(rng.randf_range(-.68,.68),rng.randf_range(.12,.43)),size*.51)
 if row==[384.,0.,0.] and rng.randf()<.29:
  var kind=[0,1,2,3,4,5,12,12,13,13,14,15][rng.randi_range(0,11)]
  for i in rng.randi_range(1,3):
   plant(kind if i==0 else 12,p+Vector2(rng.randf_range(-.44,.44),rng.randf_range(-.25,.47)),rng.randf_range(.35,.78))

func surface(id,row):
 var a=int(row[0])
 if outdoor or id==24:
  var stones=outdoor and a in [385,386,393,394]
  var type=1
  for value in row:
   var v=int(value)
   if not v or replaced(v) or (stones and v==a):continue
   if v>=240 and v<288:return 0
   if v>=384 and v!=384 and v!=387:return 0
   if v>=96 and v<144:type=4
   elif v>=144 and v<240:type=2
   elif v>=48 and v<96 or v>=288 and v<336:type=3
  return type if a else 0
 if row[1] or row[2]:return 0
 if id in [11,12,13,14,15,16]:
  if a==449:return 5
  if a in [384,385,395] or a>=144 and a<192:return 6
 elif id in [167,168,169] and a==384:return 7
 elif id==166:
  if a==384:return 3
  if a==548:return 1
 elif id==29 and a==384:return 1
 elif id==30 and a==681:return 8
 elif id in [6,7,8,17,18] and a==388:return 10
 elif a in [478,479,390]:
  if id in [23,25,26,27]:return 9
  return 10 if a==390 else 8
 return 0

# Some priority tiles paint the wall lip over a whole traversable row.
# Recover the supporting floor, without changing movement rules or exits.
func walkable_surface(id,k,w,kind):
 var row=cells[k]
 var base=int(row[0])
 if id in [11,12,13,14,15,16]:
  # The centre of the drain is an accessible fishing ledge (Map011, 6,39).
  # Only paint the walkable cell, leaving the masonry on both sides.
  if int(row[1])==537:return 69
  return 69 if base in [68,82,84] else kind
 if id in [167,168,169]:
  var top=int(row[2] if row[2] else row[1])
  if (kind==37 and top in [400,401,402]) or kind==51:return 72
 if id==29:
  if kind==63 or (kind==0 and int(row[2]) in [393,394]):return 1
  if base==388 and int(row[1]) in [416,417,418,419,424,432]:return 1
 if (kind==29 and base in [116,117,118,129,130,132,138,139,141]) or (id==30 and base in [68,81,82,84]):
  # 100 + floor material adds a narrow sill at the far edge of the tile.
  var above=int(cells[k-w][0]) if k>=w else 0
  var floor_kind=28
  if id==30:floor_kind=48 if above in [723,724,725] else 47
  elif above in [384,392]:floor_kind=24
  elif above in [385,386]:floor_kind=25
  elif id in [4,10,23,173]:floor_kind=26
  elif id in [6,7,8,17,18]:floor_kind=27
  if base==138:return floor_kind
  return 100+floor_kind
 return kind

func build(g,ground,atlas):
 if cells.is_empty():return
 var w=int(g.m.w)
 var mask=Image.create(w,int(g.m.h),false,Image.FORMAT_L8)
 for k in cells.size():
  var row=cells[k]
  var x=k%w
  var y=int(k/w)
  var kind=surface(g.map_id,row)
  if overlay(k):kind=12 if row[0]==288 else 11
  if g.map_id==12 and k in [169,189] and g.combat.state.variables.get("25",0)>=8:kind=62
  kind=town_art.cleared.get(k,kind)
  if detail.cleaned.has(k) and not (g.map_id==12 and k in [169,189] and g.combat.state.variables.get("25",0)>=8):kind=detail.cleaned[k]
  if int(g.passages.maps[str(g.map_id)].masks[k])!=15:
   kind=walkable_surface(g.map_id,k,w,kind)
  mask.set_pixel(x,y,Color(kind/255.,0,0))
  if outdoor:landscape(row,Vector2(x+.5,y+.5),g.m.h)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/field_ground.gdshader")
 mat.set_shader_parameter("atlas",atlas)
 mat.set_shader_parameter("paint",picture("floor"))
 mat.set_shader_parameter("surfaces",picture("surfaces"))
 mat.set_shader_parameter("island",detail.map_id==29)
 mat.set_shader_parameter("quarry",detail.map_id==166)
 mat.set_shader_parameter("cold",detail.cold)
 mat.set_shader_parameter("lamps",detail.lamp_map(w,int(g.m.h)))
 mat.set_shader_parameter("regions",ImageTexture.create_from_image(mask))
 mat.set_shader_parameter("outside",outdoor or g.map_id in [24,29,166])
 ground.material_override=mat
 dress(g.map_id)
 town_art.draw(self,g.map_id)
 town_art.vendors(g)
 detail.draw(self)
 for key in batches:
  var node=MeshInstance3D.new()
  node.name="Field_"+key
  node.mesh=batches[key].commit()
  var material=ShaderMaterial.new()
  material.shader=preload("res://shaders/field_props.gdshader")
  var type=["shadow","flora","trees","pavilion","garden","houses","dojo","market","goods","river","rooms","edo","depths","wares","bark","well"].find(key)
  material.set_shader_parameter("kind",type)
  if type in [5,6]:material.set_shader_parameter("entrances",picture("entrances"))
  material.set_shader_parameter("cold",detail.cold)
  material.set_shader_parameter("bounds",Vector2(g.m.w,g.m.h))
  if type==14:
   material.set_shader_parameter("sheet",picture("trees"))
   material.render_priority=-1
  elif type:material.set_shader_parameter("sheet",picture("boughs" if type==2 else key))
  else:material.render_priority=-2
  if type:material.render_priority=-1
  node.material_override=material
  materials[key]=material
  g.world.add_child(node)

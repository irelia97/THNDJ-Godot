extends RefCounted

const DIR="res://art/field/"
var metadata={}
var frontier=preload("res://scripts/frontier.gd").new()
var scenery=preload("res://scripts/scenery.gd").new()
var grove=preload("res://scripts/field_trees.gd").new()
var people=preload("res://scripts/field_people.gd").new()
var detail=preload("res://scripts/field_detail.gd").new()
var town_art=preload("res://scripts/field_town.gd").new()
var images={}
var cells=[]
var solids={}
var decor_bases={}
var floor_data={}

# Prefer original blocked ground. A new solid may occupy an open cell only
# if all eight neighbours are open and no transfer or interaction is nearby.
func decor_base(x,y,width):
 var w=detail.width
 var masks=floor_data.masks
 var origin=Vector2i(floori(x),floori(y-.45))
 var radius=1 if width>=2.5 else 0
 for delta in [Vector2i.ZERO,Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
  var pos=origin+delta
  if pos.x<=radius or pos.x>=w-1-radius or pos.y<1 or pos.y>=int(masks.size()/w)-1:continue
  var k=pos.x+w*pos.y
  var valid=true
  for index in range(k-radius,k+radius+1):
   if decor_bases.has(index) or floor_data.cells.has(str(index)):
    valid=false
    break
   # Indoor walls and empty space also have mask 15. Require open floor.
   if detail.map_id in [30,32] and (delta!=Vector2i.ZERO or masks[index]!=0):
    valid=false
    break
   if detail.map_id==30 and (detail.cleaned.get(index,0) not in [47,48] or cells[index][1]!=0):
    valid=false
    break
   if detail.map_id==29 and (detail.cleaned.get(index,0) not in [1,43] or cells[index][0]==388 or cells[index].any(func(t):return t>=560 and t<=631)):
    valid=false
    break
   if masks[index]!=15:
    if delta!=Vector2i.ZERO or radius>0:
     valid=false
     break
    for d in [0,1,-1,w,-w,w+1,w-1,-w+1,-w-1]:
     if masks[index+d]!=0 or floor_data.cells.has(str(index+d)) or decor_bases.has(index+d):
      valid=false
      break
  if not valid:continue
  for index in range(k-radius,k+radius+1):
   decor_bases[index]=true
   solids[index]=true
  return Vector2(pos.x+.5,pos.y+.94)
 return Vector2.INF
var flowers=[]

# Cell centres within solid bases only. Roof, sign and entrance events retain
# their original passability and can still be approached from the front.
func footprint(left,top,right,bottom):
 for y in range(ceili(top-.5),floori(bottom-.5)+1):
  for x in range(ceili(left-.5),floori(right-.5)+1):
   if x>=0 and x<detail.width and y>=0 and x+y*detail.width<cells.size():
    solids[x+y*detail.width]=true

func collision(id):
 if id==30:
  # The desk and the cabinet extend below the wall tiles in the MOD.
  footprint(12,11,14,12)
  footprint(13,20,15,21)
  footprint(21,20,23,22)
  footprint(17,11,19,12)
  for x in [9,10,20]:footprint(x,11,x+1,12)
  footprint(19,28,20,29)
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
  # Only the floor row under chests, bookcases and stoves is solid.
  if obj[0]=="rooms" and obj[1] in [2,3,4,12]:
   var half=obj[3]*.39
   footprint(p.x-half,p.y-1.,p.x+half,p.y)
  if obj[0]=="beds" and id==30:
   footprint(p.x-.45,p.y-3.,p.x+.45,p.y)
  if id==30 and obj[0]=="furnish" and obj[1]==0:
   # Four chairs surround the existing blocked table. Leave its east approach open.
   for dx in [-1,1]:
    for dy in [-1,1]:
     var seat=Vector2i(floori(p.x)+dx,floori(p.y-1.5)+dy)
     var index=seat.x+seat.y*detail.width
     if not floor_data.cells.has(str(index)):solids[index]=true
  if id==29 and ((obj[0]=="goods" and obj[1]==3) or obj[0]=="trees" or (obj[0]=="edo" and obj[1] in [8,9,14])):
   var k=floori(p.x)+floori(p.y-.5)*detail.width
   if not floor_data.cells.has(str(k)):solids[k]=true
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
 decor_bases.clear()
 floor_data=g.passages.maps.get(str(g.map_id),{})
 flowers.clear()
 cells=[]
 town_art.prepare(0,0,cells)
 detail.prepare(0,0,cells)
 batches.clear()
 materials.clear()
 outdoor=false
 if g.hd.is_empty() or "--classic-field" in OS.get_cmdline_user_args() or g.map_id==9:return
 if g.map_id in [32,36,37,43,44,45] or g.second.db.maps.has(str(g.map_id)) or g.interlude.rooms.maps.has(str(g.map_id)):
  detail.prepare(g.map_id,int(g.m.w),[])
  return
 if metadata.is_empty():metadata=JSON.parse_string(FileAccess.get_file_as_string(DIR+"layout.json"))
 cells=metadata.get(str(g.map_id),{}).get("layers",[])
 assert(cells.size()==int(g.m.w*g.m.h))
 town_art.prepare(g.map_id,int(g.m.w),cells)
 detail.prepare(g.map_id,int(g.m.w),cells)
 if g.map_id==22:
  # Shift the whole desk, including the approach to the mirror, one tile west.
  var masks=g.passages.maps["22"].masks
  for k in [128,129,130]:masks[k]=15
  for k in [109,131]:masks[k]=0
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
  var im=preload("res://scripts/wall_scrolls.gd").atlas() if key=="scrolls" else preload("res://scripts/hd_image.gd").art(DIR+key+".png")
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

func quad(key,idx,foot,w,h,strength=1.,depth_bias=.86,hue=-1.,interior=-1):
 var entrance=town_art.ENTRANCES.get(interior,-1)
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
  if (strength<.2 and key!="shadow") or key in ["houses","dojo"] or key=="market" and idx>=2 or key=="river" and idx in [0,1,3] or key=="goods" and idx==2 and foot.x<37:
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
   if key in ["goods","wares","rooms","beds","edo","scrolls"]:bias=.48
   if key=="wares" and idx==7:bias=.6
   if key=="goods" and idx==5:bias=.63
   pt+=Vector3(0,1,.6)*((bias+.6*rise)/1.36)
  # Store projected width / height for uniform facade scaling.
  mesh.set_color(Color(idx/16.,shade,w*sqrt(1.36)/(h*4.) if key=="houses" else strength,(entrance+1)/8. if key in ["houses","dojo"] else 1.))
  # Facades share a material. Keep the destination separate from the door style.
  if key in ["houses","dojo"]:mesh.set_uv2(Vector2(interior,0))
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

var ruin_tiles=JSON.parse_string(FileAccess.get_file_as_string("res://art/field/ruins.json"))
const CHAPTER_ROOMS={31:"hakugyoku31",33:"rift",51:"tunnel",52:"nest",70:"oasis",73:"oldcity",76:"heaven76"}
# Map 076. Trace only the upper silhouettes that can cross a walking lane.
# The first number is the original priority boundary, followed by atlas pixels.
const HEAVEN_EDGES=[
 [9, [257,568,257,521,414,521,422,512,431,509,426,521,431,522,431,568]],
 [9, [443,568,443,529,447,523,473,523,474,529,506,529,508,523,533,523,535,529,569,529,570,523,597,523,598,529,620,529,622,568]],
 [11,[254,690,258,665,263,659,276,655,291,657,301,663,307,685,307,700,255,700]],
 [11,[315,700,315,684,320,664,329,659,343,657,358,660,365,666,372,688,371,700]],
 [11,[375,684,379,663,398,643,387,630,395,626,400,629,405,620,412,627,425,622,430,628,419,639,432,649,443,678,407,693,385,691]],
 [7, [816,405,819,385,827,379,867,379,877,386,880,405]],
 [7, [940,405,942,386,951,379,993,379,1002,386,1005,405]],
 [6, [882,376,883,351,895,351,905,338,914,338,924,349,935,350,935,376]],
 [6, [313,376,315,349,322,341,351,336,372,327,391,333,423,340,433,350,435,376]],
 [6, [441,376,442,350,451,341,480,335,501,327,520,333,549,340,560,350,563,376]]
]

const HAKUGYOKU_EDGES=[
 [9,[254,550,257,510,422,510,425,550]],
 [9,[443,550,447,510,619,510,622,550]],
 [6,[290,376,294,323,311,313,349,307,386,311,418,322,423,376]],
 [6,[430,376,435,322,451,314,492,307,533,312,558,323,562,376]],
 [6,[885,375,885,318,905,318,914,308,924,318,943,318,943,375]],
 [7,[812,405,815,356,824,352,872,352,882,356,882,405]],
 [7,[951,405,953,356,964,352,1010,352,1018,356,1019,405]]
]

func room_furniture(ground,material,edges):
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for outline in edges:
  var points=PackedVector2Array()
  var coords=outline[1]
  for i in range(0,coords.size(),2):
   points.append(Vector2(coords[i],coords[i+1])/1254.)
  var indices=Geometry2D.triangulate_polygon(points)
  assert(indices.size()==3*(points.size()-2))
  for i in indices:
   var uv=points[i]
   var pos=Vector3(uv.x,0,uv.y)*20.-Vector3(10,0,10)
   var depth=(192.*.0051+.6*(outline[0]-uv.y*20.))/1.36
   mesh.set_uv(uv)
   mesh.add_vertex(pos+Vector3(0,1,.6)*depth)
 var front=MeshInstance3D.new()
 front.name="CaveScreen" if detail.map_id==52 else "HeavenFurniture" if detail.map_id==76 else "HakugyokuFurniture"
 front.mesh=mesh.commit()
 front.material_override=material.duplicate()
 front.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
 ground.add_child(front)

var road
func build(g,ground,atlas):
 road=null
 if detail.map_id==69:
  road=ShaderMaterial.new()
  road.shader=preload("res://shaders/drive.gdshader")
  road.set_shader_parameter("road",picture("drive"))
  ground.material_override=road
  return
 if cells.is_empty():
  if g.interlude.detail.rooms.has(str(detail.map_id)):
   preload("res://scripts/nao_interior.gd").build(self,g,ground)
   finish_props(g)
   return
  if detail.map_id==32:
   preload("res://scripts/mirror_hall.gd").build(self,g,ground,atlas)
  if detail.map_id in [43,44,45] and not "--scenery-baseline" in OS.get_cmdline_user_args():
   for tile in g.m.tops:detail.cleaned[int(tile[0])]=1
   var mat=StandardMaterial3D.new()
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.albedo_texture=picture("square45" if g.map_id==45 else "hall"+str(g.map_id))
   ground.material_override=mat
   if detail.map_id==43:
    # Keep the service aisle to the right of the counter reachable.
    var shop=ShaderMaterial.new()
    shop.shader=preload("res://shaders/saloon_floor.gdshader")
    shop.set_shader_parameter("hall",mat.albedo_texture)
    ground.material_override=shop
   if detail.map_id==45:
    var square=ShaderMaterial.new()
    square.shader=preload("res://shaders/plaza.gdshader")
    square.set_shader_parameter("plaza",mat.albedo_texture)
    var garden=preload("res://scripts/hd_image.gd").art("res://art/plaza_garden.png")
    garden.generate_mipmaps()
    square.set_shader_parameter("garden",ImageTexture.create_from_image(garden))
    ground.material_override=square
    frontier.banner(g)
    frontier.add_wind(g)
  if CHAPTER_ROOMS.has(detail.map_id):
   var mat=StandardMaterial3D.new()
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.albedo_texture=picture(CHAPTER_ROOMS[detail.map_id])
   if detail.map_id==52:
    # Foreground folds of the screen, traced on the original 1254 px canvas.
    room_furniture(ground,mat,[[8.15,[502,384,563,371,627,384,627,500,564,486,502,500]]])
   if detail.map_id==76:room_furniture(ground,mat,HEAVEN_EDGES)
   if detail.map_id==31:room_furniture(ground,mat,HAKUGYOKU_EDGES)
   if detail.map_id==70:
    var oasis=ShaderMaterial.new()
    oasis.shader=preload("res://shaders/oasis.gdshader")
    oasis.set_shader_parameter("ground",mat.albedo_texture)
    ground.material_override=oasis
   else:ground.material_override=mat
   for tile in g.m.tops:detail.cleaned[int(tile[0])]=1
   return
  if detail.map_id in [65,66,72]:
   var tower=ShaderMaterial.new()
   tower.shader=preload("res://shaders/tower.gdshader")
   tower.set_shader_parameter("painting",picture("summit7" if g.map_id==66 else "bridge6"))
   tower.set_shader_parameter("summit",g.map_id==66)
   tower.set_shader_parameter("crisis",g.map_id==72)
   ground.material_override=tower
   for tile in g.m.tops:detail.cleaned[int(tile[0])]=1
   return
  if detail.map_id in range(53,65):
   var terrain=ShaderMaterial.new()
   terrain.shader=preload("res://shaders/ghost_city.gdshader")
   terrain.set_shader_parameter("ground",atlas)
   terrain.set_shader_parameter("sky",g.tex(g.m.sky) if g.m.sky!="" else atlas)
   terrain.set_shader_parameter("dims",Vector2(g.m.w,g.m.h))
   terrain.set_shader_parameter("stone",picture("ruinstone"))
   terrain.set_shader_parameter("wall",picture("ruinwall"))
   var kinds=Image.create_from_data(int(g.m.w),int(g.m.h),false,Image.FORMAT_RGB8,PackedByteArray(ruin_tiles[str(g.map_id)]))
   terrain.set_shader_parameter("tiles",ImageTexture.create_from_image(kinds))
   ground.material_override=terrain
  if detail.map_id in [35,36,37,67,68,71] and not "--scenery-baseline" in OS.get_cmdline_user_args():
   frontier.build(self,g,ground,atlas)
  if detail.map_id in [32,35,36,37,67,68,71]:finish_props(g)
  return
 var w=int(g.m.w)
 var mask=Image.create(w,int(g.m.h),false,Image.FORMAT_RGB8 if g.map_id==29 else Image.FORMAT_L8)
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
  mask.set_pixel(x,y,detail.island_pixel(k,kind) if g.map_id==29 else Color(kind/255.,0,0))
  if outdoor:landscape(row,Vector2(x+.5,y+.5),g.m.h)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/field_ground.gdshader")
 mat.set_shader_parameter("atlas",atlas)
 mat.set_shader_parameter("paint",picture("floor"))
 mat.set_shader_parameter("surfaces",picture("surfaces"))
 mat.set_shader_parameter("island",detail.map_id==29)
 if detail.map_id==29:mat.set_shader_parameter("cliffs",picture("island_cliffs"))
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
 finish_props(g)

func finish_props(g):
 if not "--scenery-baseline" in OS.get_cmdline_user_args():scenery.draw(self,g)
 for key in batches:
  var node=MeshInstance3D.new()
  node.name="Field_"+key
  node.mesh=batches[key].commit()
  var material=ShaderMaterial.new()
  if key.begins_with("nao_"):
   material.shader=preload("res://shaders/frontier_props.gdshader")
   material.set_shader_parameter("sheet",picture(key))
   material.set_shader_parameter("plants",key=="nao_flora")
   material.set_shader_parameter("cliffs",key=="nao_cliff")
   material.render_priority=1 if key=="nao_flora" else -1
   node.material_override=material
   g.world.add_child(node)
   continue
  if key=="inlay":
   material.shader=preload("res://shaders/inlay.gdshader")
   material.render_priority=-3
   node.material_override=material
   g.world.add_child(node)
   continue
  material.shader=preload("res://shaders/field_props.gdshader")
  var type=["shadow","flora","trees","pavilion","garden","houses","dojo","market","goods","river","rooms","edo","depths","wares","bark","well","chapter_scenery","furnish"].find(key)
  if key=="scrolls":type=10
  if key=="beds":type=18
  if key=="sanctuary":type=19
  if key=="hall_relics":type=20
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

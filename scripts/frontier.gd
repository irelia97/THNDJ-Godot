extends RefCounted

var layout={}
func add_wind(g):
 var wind=preload("res://scripts/sand_gust.gd").new()
 wind.name="SandGust"
 wind.game=g
 wind.in_town=g.map_id in [37,45]
 g.world.add_child(wind)

func build(art,g,ground,atlas):
 if layout.is_empty():layout=JSON.parse_string(FileAccess.get_file_as_string("res://art/field/frontier.json"))
 var data=layout[str(g.map_id)]
 for k in data.clear:art.detail.cleaned[int(k)]=1
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/frontier.gdshader")
 var mask=Image.create_from_data(int(g.m.w),int(g.m.h),false,Image.FORMAT_L8,PackedByteArray(data.surface))
 mat.set_shader_parameter("kinds",ImageTexture.create_from_image(mask))
 if g.map_id!=37:
  var raised=PackedByteArray()
  var masks=g.passages.maps[str(g.map_id)].masks
  var w=int(g.m.w)
  for i in data.surface.size():
   var k=int(data.surface[i])
   var center=Vector2(i%w+.5,i/w+.5)
   if masks[i]==15:
    if k==5:outcrop(art,center,i,1.46,1.69)
    elif k not in [4,8]:desert_obstacle(art,data,center,i,w)
   else:
    # Each shared edge is visited once, including one-sided passage flags.
    for side in [0,2]:
     var neighbor=i+(w if side==0 else 1)
     if neighbor>=masks.size() or (side==2 and neighbor%w==0) or masks[neighbor]==15:continue
     if not ((int(masks[i]) & (1<<side)) or (int(masks[neighbor]) & (8>>side))):continue
     if side==0:outcrop(art,center+Vector2(0,.5),i,1.46,1.31)
     else:
      outcrop(art,center+Vector2(.5,-.23),i,.89,1.16)
      outcrop(art,center+Vector2(.5,.24),i+3,.91,1.19)
   # An isolated passable tile inside an unbroken autotile is still rock.
   # Use the artwork for the silhouette, leaving navigation untouched.
   if k==4:
    var edge=false
    for j in [i-w,i+w,i-1,i+1]:
     if j>=0 and j<data.surface.size() and abs(j%w-i%w)<=1 and int(data.surface[j])!=4 and masks[j]!=15:
      edge=true
      break
    var phase=sin(i*7.1)
    if edge and masks[i]==15:
     outcrop(art,center,i,1.77+.22*phase,1.63+.23*cos(i*2.4))
    elif not edge and g.map_id in [35,36] and (i%w+2*(i/w))%3==0:
     # Large slabs behind the broken rim. Keep the outer walking lanes clear.
     var offset=Vector2(.17*sin(i*2.91),.19*cos(i*1.74))
     outcrop(art,center+offset,i,3.72+.51*phase,2.68+.42*cos(i*3.8))
   raised.append(255 if k==4 else 0)
   raised.append(255 if k==8 and masks[i]==15 else 0)
   raised.append(255 if k==7 else 0)
  mat.set_shader_parameter("height_map",ImageTexture.create_from_image(Image.create_from_data(int(g.m.w),int(g.m.h),false,Image.FORMAT_RGB8,raised)))
  mat.set_shader_parameter("rock",art.picture("island_cliffs"))
 mat.set_shader_parameter("dims",Vector2(g.m.w,g.m.h))
 mat.set_shader_parameter("town",g.map_id==37)
 mat.set_shader_parameter("sand",art.picture("nao_sand"))
 mat.set_shader_parameter("stones",art.picture("nao_stone"))
 mat.set_shader_parameter("original",atlas)
 ground.material_override=mat
 add_wind(g)
 if g.map_id!=37:
  # 035/24 transfers from (13,4). Anchor the mine portal to the trigger.
  if g.map_id==35:
   art.quad("depths",6,Vector2(13.5,5.03),3.5,3.55,1.,.39)
  for p in data.plants:
   plant(art,p[0],p[1],p[2],p[3])
   if int(p[0])==0:plant(art,3,p[1]-.54,p[2]+.16,1.06)
  return
 # Door axes follow the original event cells. Keep the porch behind NPCs.
 for r in [
  ["inn",7.5,21.12,9.54,10.41,.82],["inn",19.5,21.12,9.54,10.41,.18],
  ["sal",31.5,21.12,9.6,10.41,.67],
  ["trader",9.96,32.25,14.34,8.66,.74],["shop",23.37,32.25,5.78,8.47,.55],
  ["ado",36.43,31.26,8.54,7.3,.9],
  ["ado",6.,6.25,10.45,8.36,.3],["trader",14.57,8.28,9.98,8.74,.6],
  ["ado",24.53,6.25,9.39,7.63,.93],["trader",38.,6.24,13.23,8.3,.21]]:
  var pos=Vector2(r[1],r[2])
  art.quad("shadow",0,pos+Vector2(.43,.21),r[3]*1.13,1.95,.8,0.,.5)
  # Mirror the north trader so the off-centre door lands on x=13.5.
  art.quad("nao_"+r[0],1 if r[0]=="trader" and r[2]<10 else 0,pos,r[3],r[4],.1,0.,r[5])
 art.quad("nao_van",0,Vector2(38.5,21.19),5.24,6.1,1.,1.35,.54)
 for p in [[0,18.29,26.95,5.1],[0,33.14,36.93,4.52],[0,14.55,36.95,3.88],
  [1,42.44,10.,2.42],[1,1.45,37.83,2.26],[1,10.59,41.,1.57],
  [1,37.43,13.,1.38],[1,2.43,11.,1.27],[1,10.42,7.,1.21],
  [3,16.53,37.19,1.69],[3,34.,37.14,1.51],[3,32.62,37.23,1.33],
  [3,43.43,14.62,1.56],[3,43.18,18.,1.71],[3,41.66,20.96,1.27],
  [3,11.57,36.95,1.31],[3,4.55,39.,1.38],[3,18.,27.,1.18],
  [3,31.5,39.12,1.38],[3,40.94,9.35,1.22],[3,3.48,24.,1.1]]:
  plant(art,p[0],p[1],p[2],p[3])
 for y in [15.49,18.17,20.93]:plant(art,2,41.83,y,1.95)
 for p in [[5,4.03,20.93,1.39],[5,28.15,20.9,1.3],[2,36.23,20.95,1.16],
  [6,19.54,40.91,1.43],[0,35.46,38.93,1.74],[0,3.58,35.94,1.4],
  [0,4.49,24.91,1.29],[2,26.42,23.96,1.3],[0,30.48,23.97,1.16],
  [5,5.32,31.95,1.56],[2,39.7,31.,1.21],[6,33.54,7.,1.15],
  [3,23.25,40.45,1.16],[7,32.91,40.33,1.45],[1,35.49,39.31,.85]]:
  art.scenery.prop(art,p[0],p[1],p[2],p[3])

# The MOD blocks the trunk, not the canopy. Paired tiles share one drawing.
func desert_obstacle(art,data,center,i,w):
 var tile=int(data.obstacles[str(i)])
 var prev=int(data.obstacles.get(str(i-1),0)) if i%w else 0
 var following=int(data.obstacles.get(str(i+1),0)) if i%w<w-1 else 0
 if (tile==422 and prev==421) or (tile==514 and prev==513):return
 var foot=center+Vector2(0,.45)
 if tile==513 and following==514:
  foot.x+=.5
  art.quad("shadow",0,foot,2.36,.62,.72,0.,.5)
  art.quad("nao_flora",0,foot+Vector2(0,.24),4.15,5.12,1.,.53,.51)
  return
 if tile in [540,548,556,453]:
  outcrop(art,center,i,1.34,1.43)
  return
 var size=1.16+.16*sin(i*4.17)
 var prop=0
 if tile==421 and following==422:
  prop=3
  foot.x+=.5
  size=2.17
 elif tile in [410,418,419,420]:
  prop=6
  size=1.42 if tile!=419 else 1.7
 elif tile==417:prop=3
 elif tile in [400,401,402]:prop=2
 art.scenery.prop(art,prop,foot.x,foot.y,size,true)

func plant(art,id,x,y,size):
 var pos=Vector2(x,y)
 # Palms block at the trunk, wells and cacti at their base. Grass is soft.
 if id!=3:
  pos=art.decor_base(x,y,.8 if id==0 else size*.8)
  if not pos.is_finite():return
 var h=size*(1.25 if id==0 else 1.08)
 art.quad("shadow",0,pos+Vector2(size*.12,.12),size*.88,size*.32,.68,0.,.5)
 art.quad("nao_flora",id,pos+Vector2(0,h*.05),size,h,1.,.53 if id==0 else .15,.5+.47*sin(x+y))

func banner(g):
 # The inscription is live type so each character stays legible at high zoom.
 var backing=MeshInstance3D.new()
 backing.mesh=PlaneMesh.new()
 backing.mesh.size=Vector2(9.86,1.01)
 backing.position=Vector3(15.,.025,4.56)
 var bg=StandardMaterial3D.new()
 bg.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 bg.albedo_color=Color("971629")
 backing.material_override=bg
 g.world.add_child(backing)
 var label=Label3D.new()
 label.font=g.hud.font
 label.font_size=64
 label.text="第三十四届鬼城挑战赛勇者招募"
 label.pixel_size=.0098
 label.outline_size=5
 label.modulate=Color("ffe38c")
 label.outline_modulate=Color("681320")
 label.rotation.x=-PI/2
 label.position=Vector3(0,.032,0)
 backing.add_child(label)

func outcrop(art,center,seed_id,w,h):
 var variation=sin(seed_id*78.233)
 var base=center+Vector2(.035*variation,.34*h+.055*cos(seed_id*7.31))
 art.quad("shadow",0,base+Vector2(.08,-.12),w*1.18,h*.68,.74,0.,.5)
 art.quad("nao_cliff",absi(int(variation*117.))%4,base,w,h*(1.+.09*variation),1.,.025,.5+.26*variation)

# Keep each event as the collision and visibility owner for its spectators.
func spectators(g,node,id,file):
 var body=node.get_child(1)
 node.get_child(0).hide()
 if file=="c137-BunnyGirl01.png":
  var side=-1 if id.get_slice("/",1)=="19" else 1
  var offset=Vector3(side*1.04,0,.91)
  body.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  body.pixel_size=.034
  body.scale=Vector3(1.14,1,1)
  body.position=offset+Vector3(0,.94,0)
  var shade=node.get_child(0)
  shade.visible=true
  shade.position=offset+Vector3(0,.025,0)
  shade.pixel_size=.012
  return
 if file in ["c热气球.png","c349-热气球.png"]:
  if id.get_slice("/",1) in ["1","2"]:
   body.position=Vector3(-1.65 if id.get_slice("/",1)=="1" else 3.68,3.45,-5.42)
  return
 var group=int(id.get_slice("/",1))-3
 if group<0 or group>3:return
 var people=["c通用-民女1.png","c012-Lancer04.png","c023-Gunner01.png","c通用-学生.png","c034-Mage02.png","c通用-民女.png","c046-Grappler01.png","c027-Cleric03.png","c013-Warrior01.png","c008-Fighter08.png","c贵族-LOLI.png","c005-Fighter05.png"]
 var side=1 if group<2 else -1
 var offset=[Vector2(-1.09,-1.29),Vector2(1.25,-.06),Vector2(.34,-.93),Vector2(.54,.91)][group]
 for j in 3:
  var part=body
  if j:
   var key="Watcher"+str(j)
   part=node.get_node_or_null(key)
   if part==null:
    part=Sprite3D.new()
    part.name=key
    part.billboard=body.billboard
    part.alpha_cut=body.alpha_cut
    part.shaded=false
    part.hframes=4
    part.vframes=4
    node.add_child(part)
  part.texture=g.field_art.people.sheet(people[group*3+j])
  part.frame=12 if j==2 else (8 if side==1 else 4)
  part.pixel_size=.032
  var place=offset+Vector2(side*[-.62,.53,.04][j],[-.24,0.,1.07][j])
  if j==2 and group==0:place+=Vector2(-.15,-.35)
  if j==2 and group==1:place+=Vector2(.29,.09)
  if j==1 and group==2:place+=Vector2(.21,-.21)
  part.position=Vector3(place.x,.84,place.y)

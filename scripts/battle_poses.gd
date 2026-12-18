extends RefCounted

var atlas=JSON.parse_string(FileAccess.get_file_as_string("res://art/battle/pose_bounds.json"))
var textures={}
# Animation 2 uses 0..36 as body poses and 37 for the dash afterimage.
# Each row of eight poses has a matching alternate costume two rows below.
# Standing heights in source pixels. Cropping a pose, including its weapon,
# must not change the scale of the body drawn from the same atlas.
const MOKOU_HEIGHT=294.
const BLADE_HEIGHT=312.
const MOON_HEIGHT=302.
const IAIDO_HEIGHT=562.
const SHEETS=["mokou_combo","outA","outB","outC","outD"]
const CELLS=[
 0,16,17,18,19,20,21,22,2,23,5,34,12,33,35,8,15,32,3,29,
 7,9,4,37,38,39,30,14,10,13,24,26,27,11,28,31,36,1]
func pose(sheet,index):
 if not textures.has(sheet):
  var im=Image.load_from_file("res://art/battle/"+sheet+".png")
  var frames=[]
  for box in atlas.bounds[sheet]:
   var tile=im.get_region(Rect2i(box[0],box[1],box[2],box[3]))
   tile.generate_mipmaps()
   frames.append(ImageTexture.create_from_image(tile))
  textures[sheet]=frames
 return textures[sheet][index]

func dojo(index):
 if not textures.has("iaido"):
  var sheet=Image.load_from_file("res://art/battle/iaido.png")
  textures.iaido=[]
  for rect in [Rect2i(130,77,420,511),Rect2i(768,14,341,576),Rect2i(116,623,386,607),Rect2i(618,694,624,535)]:
   var tile=sheet.get_region(rect)
   if textures.iaido.size()==1:
    # The guard cell was drawn with the scabbard on the attacking side.
    # Mirror the sleeve and sword layer only, keeping the gaze and feet.
    var sleeves=tile.get_region(Rect2i(0,266,341,172))
    sleeves.flip_x()
    tile.blit_rect(sleeves,Rect2i(0,0,341,172),Vector2i(0,266))
   tile.fix_alpha_edges()
   tile.generate_mipmaps()
   textures.iaido.append(ImageTexture.create_from_image(tile))
  var recover=Image.load_from_file("res://art/field/director.png").get_region(Rect2i(740,22,335,635))
  recover=recover.get_region(recover.get_used_rect())
  recover.flip_x()
  recover.resize(roundi(550.*recover.get_width()/recover.get_height()),550,Image.INTERPOLATE_LANCZOS)
  recover.generate_mipmaps()
  textures.iaido.append(ImageTexture.create_from_image(recover))
 return textures.iaido[index]

const DRAGON="b影牙巨龙.png"
func flight(seconds):
 var phase=fposmod(seconds,1.05)/1.05
 return enemy(DRAGON,[0,1,2,3,2,1][int(phase*6.)])

func enemy(name,col=0):
 if name==DRAGON:
  if not textures.has(name):
   var sheet=Image.load_from_file("res://art/battle/shadowflight.png")
   textures[name]=[]
   # Same shoulder and snout anchors across both rows of the wing cycle.
   for i in 4:
    var tile=sheet.get_region(Rect2i(26+627*(i%2),10+574*int(i/2),590,653))
    tile.fix_alpha_edges()
    tile.generate_mipmaps()
    textures[name].append(ImageTexture.create_from_image(tile))
  return textures[name][col]
 if name=="b幽幽子.png":return dojo(col+1)
 if name=="b妖梦.png":
  # The thief and party slot 5 share the white first-chapter costume.
  if not textures.has(name):
   var sheet=Image.load_from_file("res://art/battle/party_chibi.png")
   textures[name]=[]
   for region in [Rect2i(708,14,182,312),Rect2i(692,690,216,287),Rect2i(640,1355,307,250),Rect2i(698,338,207,312)]:
    var frame=sheet.get_region(region)
    frame.flip_x()
    frame.generate_mipmaps()
    textures[name].append(ImageTexture.create_from_image(frame))
  return textures[name][col]
 if name=="b蘑菇.png":return pose("caps2",col)
 if name=="b拟态门徒.png":return pose("mimic2",col)
 var row=atlas.enemies[name]
 return pose("foe%d"%row[0],int(row[1])*4+col)

func strike(obj,unit,code,height):
 var idx=CELLS[code]
 var sheet=SHEETS[int(idx/8)]
 var frame=idx%8+(0 if int(unit.id)==1 else 8)
 var tex=pose(sheet,frame)
 obj.texture=tex
 obj.region_rect=Rect2(Vector2.ZERO,tex.get_size())
 obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 obj.scale=Vector2.ONE*(height/MOKOU_HEIGHT)
 var faces_right=idx in [13,14,15,24,25,26,27,29,30,31]
 if not faces_right and idx not in [8,9,10,11,12,28]:obj.flip_h=not obj.flip_h
 obj.position.y+=(height-tex.get_height()*obj.scale.y)*.5
 if code in [31,32,33,34]:obj.position.y-=height*.22
 if code==37:obj.modulate.a*=.45

func attack_col(track,code):
 if track.enemy_cells==40:
  if code in [20,21]:return 3 if track.id=="189" and track.last>=18 else 1 if code==20 else 2
  # The source flaps wings every 50 ms. The new frames describe a whole strike.
  var frame=track.last
  if track.id=="196":return 1 if frame<3 else 2 if frame<8 else 3
  if track.id in ["150","153","186"]:return 1 if frame<8 else 2 if frame<12 else 3
  if track.departing:return 0 if frame<4 else 1 if frame<11 else 2
  return 1 if frame<9 else 2 if frame<16 else 3
 if track.enemy_cells==20:return 2 if track.last<37 else 3
 if track.enemy_cells==8:return [0,0,0,0,1,1,2,3][code]
 return [0,1,2,3,0,1,1,2,2,3][code]

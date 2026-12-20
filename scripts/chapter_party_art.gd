extends RefCounted

# Driver Merry (9) uses the ambulance only during skills. The four on-foot
# actors use a common pose order but individual stance widths and pivots.
const SHEETS={6:"tenshi",7:"iku",8:"renko",9:"merry",10:"merry"}
const ANCHOR={
 6:[412,1052,1692,412,1052,1692,412,1052,1692],
 7:[232,622,1049,250,592,1064,215,631,1089],
 8:[203,624,1067,226,588,1069,229,629,1080],
 10:[204,618,1068,230,580,1046,208,635,1075]
}
const MOTION={
 "a天子动画.png":[6,[0,7,8,1,8,0,7,7,8,0]],
 "a依玖动画.png":[7,[0,7,1,1,8,0,7,8,8,0]],
 "a莲子动画.png":[8,[7,7,8,8,7]],
 "a梅莉动画.png":[10,[7,7,8,8,7]]
}
# Scale at the sole pivot, outside the 100-unit rig. Exclude the hat,
# decorative loops and sword when matching the first chapter's head height.
const MODEL_SCALE={6:1.14,7:1.16}
func model_height(id,height):
 return height*MODEL_SCALE.get(id,1.)

var frames={}

func prepare(id):
 if id==9:
  prepare(10)
  frames[9]=frames[10]
  return
 if frames.has(id):return
 var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/"+SHEETS[id]+".png")
 sheet.convert(Image.FORMAT_RGBA8)
 var rows=[0,430,830,sheet.get_height()]
 # Long sword frames use a fixed foot pivot, including the overhead strike.
 if id==6:
  assert(sheet.get_size()==Vector2i(1920,1632))
  rows=[0,544,1088,1632]
 frames[id]=[]
 for i in 9:
  var row=i/3
  var col=i%3
  # The two lunges extend over the nominal boundary with the wind-up.
  var cols=[0,440,785,sheet.get_width()] if row==2 else [0,407,845,sheet.get_width()]
  if id==6:cols=[0,640,1280,1920]
  var part=sheet.get_region(Rect2i(cols[col],rows[row],cols[col+1]-cols[col],rows[row+1]-rows[row]))
  var pixels=part.get_data()
  for j in range(3,pixels.size(),4):
   pixels[j]=clampi((int(pixels[j])-48)*255/190,0,255)
  part.set_data(part.get_width(),part.get_height(),false,Image.FORMAT_RGBA8,pixels)
  var bounds=part.get_used_rect()
  var image=part.get_region(bounds)
  image.fix_alpha_edges()
  image.generate_mipmaps()
  frames[id].append([ImageTexture.create_from_image(image),ANCHOR[id][i]-cols[col]-bounds.position.x])

func sample(id,pose,foot,height):
 prepare(id)
 var data=frames[id][pose]
 var scale=height*.94/frames[id][0][0].get_height()
 var size=data[0].get_size()*scale
 return [data[0],Rect2(foot-Vector2(data[1]*scale,size.y),size)]

func paint(b,h,id,pose,foot,height,tint,slot):
 var frame=sample(id,pose,foot,height)
 var box=frame[1]
 if pose==5:
  box.position.y=foot.y-height*.48-box.size.y*.5
  if id!=6:box.position.x=foot.x-box.size.x*.5
 if pose==0:b.idle_transform(h,foot,slot)
 h.draw_texture_rect(frame[0],box,false)
 if tint.a>0.:h.draw_texture_rect(b.mask_for(frame[0]),box,false,tint)
 if pose==0:h.draw_set_transform_matrix(Transform2D.IDENTITY)
 return box

func bind(track,id,slot,name):
 var action=MOTION.get(name)
 if action==null or action[0]!=(10 if id==9 else id):return
 track.performer=slot
 track.actor_cells=action[1].size()
 track.chapter_poses=action[1]

func strike(obj,id,pose,height,cell):
 var pivot=obj.position+Vector2(0,height*.5-5.)
 var frame=sample(id,pose,pivot,model_height(id,height)*cell[3]/100.)
 obj.texture=frame[0]
 obj.region_rect=Rect2(Vector2.ZERO,obj.texture.get_size())
 obj.scale=frame[1].size/obj.texture.get_size()
 var shift=frame[1].get_center()-pivot
 if obj.flip_h:shift.x=-shift.x
 obj.position=pivot+shift.rotated(obj.rotation)
 obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 obj.material=null
 obj.show()


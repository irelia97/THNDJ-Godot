extends RefCounted

const HEADS={
 "lianzi": ["lianzi","lianziangry","lianziangry2","lianziem","lianzihappy","lianzisup","lianzisup2","lianzithink","lianzithink2"],
 "meili": ["meili","meili2","meiliangry","meiliem","meilihappy","meilisup","meilisup2","meilisup3"],
 "tenshi": ["tenshi","tenshiM","tenshiangry","tenshiangry2","tenshiblood","tenshiblood2","tenshicry","tenshicry2","tenshiem","tenshihappy","tenshihappy2","tenshipain","tenshisup","tenshisup2"],
 "iku": ["iku","ikuangry","ikublood","ikublood2","ikuem","ikuem2","ikuem3","ikuhappy","ikuhappy2","ikunil","ikusay","ikusup","ikusup2"],
 "mima": ["mimaangry","mimaangry2","mimaangry3","mimaem","mimahappy","mimahappy2"],
 "suika": ["suika","suikaangry","suikaem","suikahappy","suikasup","suikasup2"],
 "yougi": ["yougi","yougi2","yougiangry","yougiangry2","yougiangry3","yougicry","yougicry2","yougidis","yougihappy","yougihappy2"]
}
const PANELS={"p莲子立体绘.png":0,"p梅莉立体绘.png":1,"p比那名居天子立体绘.png":2,"p永江衣玖立体绘.png":3,"p美铃立体绘.png":4}
# Transparent gutters between flowing cloth, in master atlas coordinates.
const SEAMS=[
 [[1080,647],[1102,634],[1254,558]],
 [[667,515],[684,502],[703,491],[853,482],[1024,522]],
 [[447,1017],[485,1035],[522,1039],[669,1049],[884,1026],[1024,1005]]
]
const HEROINE_DIR="res://art/dialogue/heroines/"
var heads={}
func _init():
 # Separate files preserve the wide hK2black4 frame and load only the expression in use.
 for file in DirAccess.get_files_at(HEROINE_DIR):
  if file.get_extension() in ["png","webp"]:
   heads[file.get_basename()+".png"]=HEROINE_DIR+file
 for key in HEADS:
  var names=HEADS[key]
  for i in names.size():
   heads["h"+names[i]+".png"]=[key,i,4 if names.size()>9 else 3]

func seam(index,y):
 for edge in SEAMS[index]:
  if y<edge[0]:return edge[1]
 return 0

func panel(sheet,id):
 var height=sheet.get_height()
 var width=roundi(height*4./3.)
 var canvas=Image.create(width,height,false,Image.FORMAT_RGBA8)
 var dx=[24,width-24-sheet.get_width(),width/2-260,width/2-766,32-1009][id]
 for y in height:
  var left=seam(maxi(0,id-2),y) if id in [1,3,4] else 0
  var right=seam(0 if id==0 else id-1,y) if id in [0,2,3] else sheet.get_width()
  canvas.blit_rect(sheet,Rect2i(left,y,right-left,1),Vector2i(dx+left,y))
 return canvas

func texture(n):
 if heads.get(n) is String:
  return make_texture(Image.load_from_file(heads[n]),false)
 var full=PANELS.has(n)
 var key=("travellers" if PANELS[n]<2 else "new_costumes") if full else heads[n][0]
 var sheet=preload("res://scripts/hd_image.gd").art("res://art/dialogue/"+key+".png")
 sheet.convert(Image.FORMAT_RGBA8)
 var piece
 if full:
  piece=panel(sheet,PANELS[n])
 else:
  var i= heads[n][1]
  var cols=heads[n][2]
  var side=sheet.get_width()/float(cols)
  var x=roundi(i%cols*side)
  var y=roundi(int(i/cols)*side)
  if key=="lianzi":x=[26,419,812][i%3]
  piece=sheet.get_region(Rect2i(x,y,393 if key=="lianzi" else floori(side),floori(side)))
  if n=="htenshicry.png":
   # The MOD's open-mouth pose has dry eyes. Use the same eye and cheek
   # as the neutral pose, keeping the speaking frame's brows and mouth.
   piece.blit_rect(sheet,Rect2i(157,125,46,47),Vector2i(157,124))
 return make_texture(piece,full)

func make_texture(piece,full):
 piece.fix_alpha_edges()
 piece.generate_mipmaps()
 var result=ImageTexture.create_from_image(piece)
 if full:result.set_size_override(Vector2i(640,480))
 return result

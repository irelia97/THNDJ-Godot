extends RefCounted
# Read the same gallery flags as the MOD. Only the first three have a sealed variant.
const EXILE="在幻想乡毁灭事件发生之后，由于自身不老不死能力的缘故而得以幸免，后通过次元狭缝来到了这边的世界，与八云紫接触之后，为了流离失所的幻想乡民能够平安地在新世界生活并有朝一日安全地回归幻想乡而努力着。"
const ENTRIES=[
 ["Fujiwara no Mokou","","？？？","ef8865",EXILE],
 ["Houraisan Kaguya","","？？？","a7c8ff",EXILE],
 ["Yukari Yakumo","境界中驻足的妖怪贤者","？？？","df9af2","妖怪中的贤者，也是始终默默观察并守护幻想乡的存在。幻想乡毁灭事件之前就游走于幻想乡各地试图说服大家团结一致共同对抗即将到来的灾厄，但由于幻想乡各势力都自视甚高或者有着自身的理由不愿共同协作，作战计划失败，幻想乡全灭。之后，八云紫在次元之中以自己的力量建立了隙间之里平台，为的就是使不经意间恢复幻想乡记忆的同伴能够有一个回归的归属。以前似乎经常利用境界的力量游走于各地，但在隙间之里架构完毕后就不常出门了，经常保持着一副装嫩的态度老谋深算大智若愚地为人处世，但实际幕后似乎做了非常多的事情，似乎一直在以一个游戏的角度看待着幻想乡的毁灭与重生，而且似乎对于幻想乡民的回归并不是非常热衷。"],
 ["Youmu Konpaku","修行的庭师","室江镇","9bdace","在幻想乡毁灭事件发生之后，无能幸免的魂魄妖梦转世在了普通的剑道世家，由于祖父的去世以及推荐来到了室江镇白玉楼剑道馆进行剑道的学习，本身个性善良，比较容易逆来顺受，但是握起竹刀的时候似乎还是会多多少少有些叛逆，希望用自己的剑去守护的心意不会因为转世而消退，在经历了白玉楼袭击事件之后幻想乡的记忆得到了复苏，虽然灵能力还达不到曾经的水准，何时才能重新唤回白楼和楼观，找回自己的半灵成为曾经那个一剑逍遥的庭师大概会成为妖梦今后努力的目标，当然，现在的她应该也还会带好室江镇白玉楼的大家，让那些手握竹刀的少女们体会到剑道的乐趣吧。"],
 ["Saigyouji Yuyuko","","室江镇","ffa8c9","在幻想乡毁灭事件发生之时，为了不使本已是灵体化的自身在动荡中彻底消亡，西行寺幽幽子借助了西行妖最后的力量进行了强制转世得以逃过一劫。转世之后的幽幽子失去了过去的记忆，化名为五十岚十兵卫在室江镇以剑道馆的馆长身份指引着剑道门徒们的修练，虽然悉心对妖梦关照，但无奈妖梦不能理解那份苦心。之后在白玉楼遇袭事件中，幽幽子被不明人士拉拢，强硬拒绝后遇害，在妖梦的诚挚呼唤以及八云紫的手段下，得以以灵魂的身份重新成为幻想乡的亡灵小姐。个性认真，暗暗关心着妖梦的一举一动，不过贪吃的毛病似乎在转世之后也没有得到根本性的转变。"]
]
var sheets={}
func portrait(i):
 var key="gallery_portraits" if i<3 else "gallery_dojo"
 if not sheets.has(key):
  var image=Image.load_from_file("res://art/"+key+".png")
  image.generate_mipmaps()
  sheets[key]=ImageTexture.create_from_image(image)
 var tex=sheets[key]
 var width=tex.get_width()/(3. if i<3 else 2.)
 return [tex,Rect2((i if i<3 else i-3)*width+3,1,width-6,tex.get_height()-2)]

func draw(h):
 var g=h.g
 var state=g.combat.state
 var keys=state.gallery.keys()
 keys.sort()
 var id=keys[g.page]
 var i=int(id)-1
 var info=ENTRIES[i]
 var accent=Color(info[3])
 var art=portrait(i)
 var full=g.gallery_full
 var opened=i>=3 or state.get("gallery_mod",{}).get(id)==id+"_1"
 h.box(0,0,1280,720,Color("0b1025"))
 h.skin.glow(486,341,628,Color(accent,.6))
 h.skin.drift(10,0,1260,718,84)
 var x=55 if full else 327
 var rect=Rect2(x,41,526,634) if full else Rect2(x,107,427,514)
 h.draw_rect(rect.grow(5),Color("16182c"))
 h.draw_rect(rect.grow(5),Color(accent,.55),false,1.5)
 h.draw_texture_rect_region(art[0],rect,art[1])
 h.draw_rect(rect.grow(1),h.GOLD,false,1.5)
 for corner in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
  h.skin.star(corner.x,corner.y,8,h.GOLD)
 if not full:
  h.txt(52,69,"角色图鉴",38,h.PAPER,h.serif)
  h.draw_string(h.font,Vector2(808,61),"已收录    %02d   /   %02d"%[keys.size(),g.gallery.size()],2,404,18,h.DIM)
  h.rule(56,84,1156)
  for j in keys.size():
   var y=147+93*j
   var on=j==g.page
   if on:h.skin.ribbon(31,y-6,264,69,accent.darkened(.56),true)
   else:h.box(58,y+70,204,1,Color("7583a349"))
   h.txt(61,y+34,keys[j],16,h.GOLD if on else h.DIM)
   h.txt(110,y+36,g.gallery[keys[j]][0],22,h.PAPER if on else Color("c5c9de"))
  h.rule(56,649,1156)
  h.txt(55,690,"↑ ↓  选择角色        ENTER  放大查看        ESC  返回",18,h.DIM)
 var left=631 if full else 801
 var width=1212-left
 var top=92 if full else 136
 h.txt(left,top,info[0],17,accent)
 h.txt(left,top+56,g.gallery[id][0],41,h.PAPER,h.serif)
 h.txt(left,top+92,info[1],19,accent)
 h.rule(left,top+114,width)
 h.skin.star(left+width,top+114,6,h.GOLD)
 if opened:
  h.draw_multiline_string(h.font,Vector2(left,top+151),info[4],0,width,21 if full else 17,-1,h.PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
 else:
  h.skin.butterfly(left+width*.5,top+207,26,-.25)
  h.draw_string(h.serif,Vector2(left,top+272),"暂 无 资 料",1,width,24,h.DIM)
 h.rule(left,top+445,width)
 h.txt(left,top+477,"发现地点",17,h.DIM)
 h.txt(left+112,top+477,info[2],19,h.PAPER)
 if full:h.txt(left,664,"↑ ↓  切换角色        ESC  返回列表",18,h.DIM)

const STANDING=["p妹红出场立体绘.png","p辉夜登场立体绘.png","p八云紫立体绘.png","p妖梦立体绘.png","p幽幽子立体绘.png"]
const ACTORS=["profile_藤原 妹红.png","profile_蓬莱山 辉夜.png","","profile_魂魄 妖梦.png"]
var frames={}
func texture(file):
 if not file is String or file=="":return null
 var index=STANDING.find(file)
 if index<0:index=ACTORS.find(file)
 if index<0:return null
 var key=STANDING[index]
 if frames.has(key):return frames[key]
 var tile
 if index==4:
  tile=Image.load_from_file("res://art/master.png")
 else:
  if not sheets.has("standing"):sheets["standing"]=Image.load_from_file("res://art/standing.png")
  var source=sheets["standing"]
  var edges=[35,454,879,1315,1725]
  tile=source.get_region(Rect2i(edges[index],0,edges[index+1]-edges[index],source.get_height()))
 tile.fix_alpha_edges()
 tile.generate_mipmaps()
 frames[key]=ImageTexture.create_from_image(tile)
 return frames[key]

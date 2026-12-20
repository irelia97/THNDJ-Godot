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
var portraits={}
func portrait(_g,id):
 if not portraits.has(id):
  var panel
  if id=="005":
   panel=preload("res://scripts/hd_image.gd").art("res://art/gallery_yuyuko.png")
  else:
   var dojo=id=="004"
   var sheet=preload("res://scripts/hd_image.gd").art("res://art/gallery_dojo.png" if dojo else "res://art/gallery_portraits.png")
   var width=sheet.get_width()/(2 if dojo else 3)
   var column=0 if dojo else int(id)-1
   panel=sheet.get_region(Rect2i(column*width+2,0,width-4,sheet.get_height()))
  panel.generate_mipmaps()
  var tex=ImageTexture.create_from_image(panel)
  portraits[id]=[tex,Rect2(Vector2.ZERO,tex.get_size())]
 return portraits[id]

# Script 218 enumerates 001..075, including cards not yet installed.
const TOTAL=75
func slot(index):
 return "%03d"%(index+1)

func unlocked(g,index):
 var id=slot(index)
 return g.gallery.has(id) and int(g.combat.state.get("gallery",{}).get(id,0))>0

func move(g,k,step):
 if not g.gallery_full:
  g.page=g.sys.book_move(g.page,k,step,TOTAL)
 elif step:
  for offset in range(1,TOTAL+1):
   var candidate=posmod(g.page+offset*step,TOTAL)
   if unlocked(g,candidate):
    g.page=candidate
    break

func draw_list(h,g):
 var count=0
 for n in TOTAL:
  if unlocked(g,n):count+=1
 h.txt(52,69,"角色图鉴",38,h.PAPER,h.serif)
 h.draw_string(h.font,Vector2(808,61),"已收录    %02d   /   %02d"%[count,TOTAL],2,404,18,h.DIM)
 h.rule(56,84,1156)
 var first=int(g.page/g.sys.BOOK_PAGE_SIZE)*g.sys.BOOK_PAGE_SIZE
 for n in range(first,mini(TOTAL,first+g.sys.BOOK_PAGE_SIZE)):
  var x=32+219*(n%2)
  var y=113+51*int((n-first)/2)
  var on=n==g.page
  var known=unlocked(g,n)
  if on:h.skin.ribbon(x,y,216,45,Color("644460"),true)
  else:h.box(x+13,y+45,190,1,Color("7583a349"))
  h.txt(x+15,y+29,slot(n),15,h.GOLD if on else h.DIM)
  h.moon.fit(g.gallery[slot(n)][0] if known else "？？？",x+55,y+30,150,17,h.PAPER if known else h.DIM)
 h.rule(56,649,1156)
 h.txt(55,690,"方向键  选择角色      Q/R  翻页      ENTER  放大已收录角色      ESC  返回",18,h.DIM)
 h.txt(1090,690,"%d / %d"%[g.page+1,TOTAL],18,h.DIM)

func draw(h):
 var g=h.g
 var state=g.combat.state
 var id=slot(g.page)
 var i=g.page
 var full=g.gallery_full and unlocked(g,i)
 h.box(0,0,1280,720,Color("0b1025"))
 if not full:draw_list(h,g)
 if not unlocked(g,i):
  h.skin.moon(855,325,80)
  h.draw_string(h.serif,Vector2(483,475),"？？？",1,734,34,h.DIM)
  return
 if i>=ENTRIES.size():
  var panel=Rect2(160,0,960,720) if full else Rect2(485,92,728,546)
  h.draw_texture_rect(g.tex(g.gallery[id][1]),panel,false)
  return
 var info=ENTRIES[i]
 var accent=Color(info[3])
 var art=portrait(g,id)
 var opened=i>=3 or state.get("gallery_mod",{}).get(id)==id+"_1"
 h.skin.glow(676,341,395,Color(accent,.6))
 h.skin.drift(475,0,790,718,54)
 var x=55 if full else 485
 var rect=Rect2(x,41,526,634) if full else Rect2(x,160,335,404)
 h.draw_rect(rect.grow(5),Color("16182c"))
 h.draw_rect(rect.grow(5),Color(accent,.55),false,1.5)
 h.draw_texture_rect_region(art[0],rect,art[1])
 h.draw_rect(rect.grow(1),h.GOLD,false,1.5)
 for corner in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
  h.skin.star(corner.x,corner.y,8,h.GOLD)
 var left=631 if full else 850
 var width=1212-left
 var top=92 if full else 136
 h.txt(left,top,info[0],17,accent)
 h.txt(left,top+56,g.gallery[id][0],41,h.PAPER,h.serif)
 h.txt(left,top+92,info[1],19,accent)
 h.rule(left,top+114,width)
 h.skin.star(left+width,top+114,6,h.GOLD)
 if opened:
  h.draw_multiline_string(h.font,Vector2(left,top+151),info[4],0,width,21 if full else 16,-1,h.PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
 else:
  h.skin.butterfly(left+width*.5,top+207,26,-.25)
  h.draw_string(h.serif,Vector2(left,top+272),"暂 无 资 料",1,width,24,h.DIM)
 h.rule(left,top+445,width)
 h.txt(left,top+477,"发现地点",17,h.DIM)
 h.txt(left+112,top+477,info[2],19,h.PAPER)
 if full:h.txt(left,664,"↑ ↓  切换角色        ESC  返回列表",18,h.DIM)

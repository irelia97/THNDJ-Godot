extends RefCounted
# Each transparent master contains a portrait, front, left and back.
const FILES=["c152-Animal02.png","cS娘.png","cM娘.png","bS娘.png","hVisitorS.png","hVisitorM.png","hVisitorM0.png", "hVisitorM1.png", "hVisitorM2.png", "hVisitorM3.png", "hVisitorS0.png", "hVisitorS1.png", "hVisitorS2.png", "hVisitorS3.png"]
const BOUNDS=[
 [Rect2i(5,103,578,762),Rect2i(641,235,253,576),Rect2i(946,234,245,575),Rect2i(1246,234,241,575)],
 [Rect2i(2,42,652,907),Rect2i(671,235,245,573),Rect2i(968,235,235,572),Rect2i(1248,235,242,573)]]
var cache={}

# Match the original line before localization, including when reading a saved scene.
const MOODS={
 "S欢迎光临神秘的网络商店。": 0,
 "S本店会向你随机展示一些平时难以见到的珍贵产品。": 0,
 "S如果有您相中的产品，请您不要犹豫尽快订货。": 0,
 "S那么亲爱的客人，您需要什么呢？": 0,
 "S感谢您的购物，谢谢惠顾哟～": 0,
 "S真，真是太感谢了||||": 0,
 "S然后，这个小礼物给你们好了……": 0,
 "S里面有不少最新的游戏可以给你们玩，缓解一下旅途的疲劳吧> <": 0,
 "S你开心就好啦> <": 0,
 "S你们请好好玩吧||||": 0,
 "S啊……啊…………": 1,
 "S哎？哎？！": 1,
 "S居，居然被勒索了……": 1,
 "S不过，不过呢！": 1,
 "S居然利用修改游戏的方法取胜，太狡猾了||||": 1,
 "S呜喵…………": 2,
 "S怎……怎么能这样……": 2,
 "S那是很重要的东西啊……": 2,
 "S再，再诚恳地拜托你们一次……": 2,
 "S还给我，好吗？": 2,
 "S呜呜……一直被欺负了……": 2,
 "S重，重要的东西用武力也得夺回来的||||": 3,
 "S不过现在，心情有点不好了|||": 3,
 "S现在要惩罚你们一下，我会努力起来的！": 3,
 "S要开始了||||||||": 3,
 "S还，还装傻……": 3,
 "S这样的人，不能原谅的||||": 3,
 "S我真的觉得游戏没有难到必须修改才能取胜的地步啊|||": 3,
 "S战斗上打不赢的话，就用剧情来惩罚一下好了|||": 3,
 "S真正的惩罚，应该稍微用匕首把身体切开一些，然后轻轻剖开对里面进行攻击的吧|||": 3,
 "S不是开玩笑哦。": 3,
 "S我很认真的，现在。": 3,
 "S因为我的心情这次真的不太好呢。": 3,
 "MForbidden——": 3,
 "M503——": 3,
 "M该页无法显示。": 3,
 "S于是欢迎光临，今天要买些什么东西呢？": 0,
 "S我们的礼品商店业务也开通了。": 0,
 "S礼品商店里会出售一些珍稀的好东西。": 0,
 "S但是只有谜之魂体才能作为兑换币哦。": 0,
 "S想看看什么呢？": 0,
 "S以后还请一如既往多多支持网络商店||||": 0,
 "S祝大家玩得愉快|||||||": 0,
 "S于是这个给你！！": 0,
 "S这样大概就不觉得很亏心了|||": 0,
 "S呜！！！": 1,
 "S别，别随便给人家扣奇怪的称号||||": 1,
 "S一下子爆掉了||||": 1,
 "S啊……似乎说了多余的话||||": 1,
 "S数据全没了||||": 2,
 "S哭了很久………………………………": 2,
 "S呜…………": 2,
 "S强人所难啊…………": 2,
 "M喂！！！": 0,
 "M开玩笑而已不要真的关电脑啊！！！": 0,
 "M哦，是这个！！": 1,
 "M呃……已经来了么……": 2,
 "M好啦……": 2,
 "M不过如此想来其实评价值全0也是很难做到的吧……？": 2,
 "M评价值全0会不会有什么意外的惊喜呢…": 2,
 "M话说那个东西真的不是改良版的幻想飞艇么？": 2,
 "M认真地进行一点点温馨提示好啦……": 3,
 "M比那名居天子似乎因为嘴馋很想让人帮忙买吃的呢。": 3,
 "M不过请稍微注意一点吧。": 3,
 "M如果不把她需要的食物亲自交到她手里的话或许得不到期望的评价哟。": 3,
 "M一般而言在冒险过程中如果击倒了不论看上去还是打上去都很奇特的敌人的话…": 3,
 "M八云紫那里都会有可能提高评价值的吧？": 3,
 "M当然这一定律同样适用在平时的自由冒险也就是章间活动中！": 3,
 "M虽然不太清楚这边世界的交易法则……": 3,
 "M不过卖出的东西似乎可以在同一城镇的店里再买回来。": 3,
 "M当然价格可能会高一些就是了……": 3,
 "M如果每次冒险都表现十分出色都获得S的评价或许是很值得炫耀的事情。": 3,
 "M全S的评价就算到最后也可以得到最大的惊喜。": 3,
 "M在一些表面上看不到但是实际却能走到的地方说不定有隐藏的宝箱。": 3,
 "M这里面的东西一般都不是俗物。": 3,
 "M当然这得很仔细地去搜索才行啦。": 3,
 "M新的世界的旅行绝对会比之前的世界要困难得多的。": 3,
 "M如果想混得轻松一点的话……": 3,
 "M请偷偷做好大量的准备哦。": 3,
 "M据说如果选择了「葬魂乱舞」潜能与「贤月科技」潜能，在新的世界似乎稍微占一些便宜。": 3,
 "M直江津镇的热气球似乎是可以乘坐的。": 3,
 "M谁都有出门的时候，如果一时找不到想拜访的人，那么就多和她的邻居们聊聊天打发时间，或许她就会回来了。": 3,
 "M可恶啊！！！": 0,
 "M什么都想不出来，不知道怎么写啊！": 0,
 "M别无视我！！！": 0,
 "M哎？": 1,
 "M喂，你们！": 1,
 "M突然感觉有点思路了，我得迅速先把本周的连载写出来再说！": 1,
 "M不再想点创意什么的真难搞定啊，杂志社还再催稿，游戏还得剧本，忙死了！！": 2,
 "M想找个清净宽敞的地方增加思路，可是只想好好休息几天玩游戏又懒得写文！！": 2,
 "M郁闷了…………怎么办啊…………": 2,
 "M呃…………": 2,
 "M（要是说认识不就变成剧透了么……）": 2,
 "M啊啊，其实是这样的，嗯，我不认识你们。": 2,
 "M呃……差不多啦。": 2,
 "M稍微有点兴趣，随手写两笔而已，只不过没什么名气也不入流，别多问了。": 2,
 "M啊不，我是说原来你们经历了这样的事情啊。": 2,
 "M别太过期待，也别觉得能太容易得到就是了。": 2,
 "M果然连载一年多的文章总还是会遇到难以继续下文读者群流逝的瓶颈啊！！": 3,
 "M于是这周的连载又得拖稿么？那会死翘翘的啊！！": 3,
 "M只是看你们的穿着打扮言行举止推理出你们应该是在世界范围内到处周游的旅行者。": 3,
 "M原来如此呢，一句话带过了大量剧情省了不少力。": 3,
 "M剑道馆的异变事件，唔……": 3,
 "M以后如果收集多了再碰到我会给你们超棒的好处哦，大概。": 3,
 "M郁闷，为什么非得到这种地方来赶稿啊……": 0,
 "M可恶又赶不完稿子了怎么办！！": 0,
 "M这里已经快热死了！！": 0,
 "M是你们，居然攻占到直江津镇来了啊。": 1,
 "M好热…………": 2,
 "M虽然长时间开空调对身体不好，不过一直呆在这么炎热的地方也很烦的吧……": 2,
 "M不停流汗不停流汗手臂上都是湿湿的……": 2,
 "M还得垫几张纸啊，要不然连本子上都弄潮了就没法写字了……": 2,
 "M这么燥热的天气根本让人静不下心来吧！": 2,
 "M先买杯果汁喝好了…………哎？": 2,
 "M虽然我没什么自信，不过过个几年说不定这个的价值会有翻倍的。": 2,
 "M108K的剧本应该是最短的一章啦，以后的路还很长。": 3,
 "M原来如此原来如此。": 3,
 "M鬼城的探索。": 3,
 "M嗯嗯，记下来了，原来你们走的是GE啊。": 3,
 "M嗯嗯，记下来了，原来你们走的是BE啊。": 3,
 "M说不定石球的机关以后还有用到。": 3,
 "M把这个卖了的话会遭天谴的哦。": 3,
 "M于是接下来的旅行可不会那么轻松了。": 3,
 "M\\c[2]如果是在食物和天敌之间进行选择，大概还是去一起吃掉食物比较妥当吧。\\c[0]": 3
}

func portrait(event,name,line=""):
 var file=base_portrait(event,name)
 if file=="":return ""
 var letter=file[8]
 var index=MOODS.get(letter+line,-1)
 return file if index<0 else "hVisitor"+letter+str(index)+".png"

func base_portrait(event,name):
 if event in ["030/4/2","030/4/3"]:
  if name in ["乖巧的少女","帽子上镶着S的少女"]:return "hVisitorS.png"
 if event in ["010/19/1","043/12/1"] and (name.begins_with("橙色服装的少女") or name=="帽子上镶着M的少女"):return "hVisitorM.png"
 return ""

func badge(src,id,center,size):
 var mark=Image.new()
 var path="M33 18 C14 8 6 29 24 32 C42 35 34 55 14 46" if id==0 else "M10 48 L10 16 L24 35 L38 16 L38 48"
 var color="155692" if id==0 else "a75116"
 var svg='<svg width="48" height="64" xmlns="http://www.w3.org/2000/svg"><ellipse cx="24" cy="32" rx="23" ry="31" fill="#'+color+'" stroke="#ffdf99" stroke-width="2"/><path d="'+path+'" fill="none" stroke="#fff9de" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/></svg>'
 if mark.load_svg_from_string(svg,size/64.)==OK:
  src.blend_rect(mark,Rect2i(Vector2i.ZERO,mark.get_size()),center-mark.get_size()/2)

func get_art(file):
 if cache.has(file):return cache[file]
 if file.begins_with("hVisitor") and file.length()==14:
  var letter=file[8]
  var page=preload("res://scripts/hd_image.gd").art("res://art/field/visitor_"+letter+"_moods.png")
  page.convert(Image.FORMAT_RGBA8)
  for n in 4:
   var tile=page.get_region(Rect2i(512*(n%2),768*(n/2),512,768))
   # The atlas has faint alpha in the gutters. Keep the flat shoulder edge flush.
   var top=16 if letter=="M" else (48 if n<2 else 16)
   var bottom=(690 if n<2 else 658) if letter=="M" else (688 if n<2 else 656)
   var portrait=tile.get_region(Rect2i(0,top,512,bottom-top))
   portrait.fix_alpha_edges()
   portrait.generate_mipmaps()
   cache["hVisitor"+letter+str(n)+".png"]=ImageTexture.create_from_image(portrait)
  return cache[file]
 if file=="c152-Animal02.png":
  var cat=preload("res://scripts/hd_image.gd").art("res://art/field/visitor_cat.png")
  cat.convert(Image.FORMAT_RGBA8)
  var sheet=Image.create(768,768,false,Image.FORMAT_RGBA8)
  for dir in 4:
   var piece=cat.get_region(Rect2i([208,854,854,1650][dir],140,465,462))
   if dir==2:piece.flip_x()
   piece.fix_alpha_edges()
   piece.resize(170,169,Image.INTERPOLATE_LANCZOS)
   for frame in 4:
    var pad=Vector2i(frame*192+11,dir*192+27-2*(frame%2))
    sheet.blit_rect(piece,Rect2i(0,0,170,165),pad)
  sheet.fix_alpha_edges()
  sheet.generate_mipmaps()
  var kitten=ImageTexture.create_from_image(sheet)
  kitten.set_size_override(Vector2i(128,128))
  cache[file]=kitten
  return kitten
 var id=1 if file in ["cM娘.png","hVisitorM.png"] else 0
 var src=preload("res://scripts/hd_image.gd").art("res://art/field/visitor_"+("M" if id else "S")+".png")
 src.convert(Image.FORMAT_RGBA8)
 badge(src,id,Vector2i(412,131) if id else Vector2i(337,187),148.)
 badge(src,id,Vector2i(794,281) if id else Vector2i(770,285),65.)
 var portrait_image=src.get_region(BOUNDS[id][0])
 portrait_image.fix_alpha_edges()
 portrait_image.generate_mipmaps()
 cache["hVisitorM.png" if id else "hVisitorS.png"]=ImageTexture.create_from_image(portrait_image)
 var atlas=Image.create(768,1152,false,Image.FORMAT_RGBA8)
 for row in 4:
  var part=src.get_region(BOUNDS[id][[1,2,2,3][row]])
  if row==2:part.flip_x()
  part.fix_alpha_edges()
  if row==2 and id==0:
   var foe=part.duplicate()
   foe.generate_mipmaps()
   cache["bS娘.png"]=ImageTexture.create_from_image(foe)
  part.resize(roundi(266.*part.get_width()/part.get_height()),266,Image.INTERPOLATE_LANCZOS)
  for col in 4:
   var dest=Vector2i(col*192+(192-part.get_width())/2,row*288+10)
   var step=[0,1,0,-1][col]
   var split=part.get_width()/2
   for y in 266:
    var lift=roundi(9.*smoothstep(188.,242.,y))*step
    var swing=roundi(3.*sin(PI*y/266.))*step
    for side in 2:
     var x=side*split
     var width=split if side==0 else part.get_width()-split
     var dy=-maxi(0,lift if side==0 else -lift)
     atlas.blit_rect(part,Rect2i(x,y,width,1),dest+Vector2i(x+swing,y+dy))
 atlas.fix_alpha_edges()
 atlas.generate_mipmaps()
 var texture=ImageTexture.create_from_image(atlas)
 texture.set_size_override(Vector2i(128,192))
 cache["cM娘.png" if id else "cS娘.png"]=texture
 return cache[file]

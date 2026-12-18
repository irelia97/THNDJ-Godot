extends RefCounted
var rules=JSON.parse_string(FileAccess.get_file_as_string("res://assets/menu_rules.json"))
var g
var b
var slot=-1
var picking=false
var cursor=0
var notice=""
var bag_index=0
var category=0
var recipient=0
var sorting=false
var confirming=false
var confirm_yes=true
var shop_sale=false
var amount=1
var bag_target=false
var profile_effect=0
func setup(game):
 g=game
 b=g.combat
 rules.goods["英雄之书"].icon="i界面-英雄之书.png"
 var extras=JSON.parse_string(FileAccess.get_file_as_string("res://art/ink/loot.json"))
 for item in extras:
  if rules.goods.has(item) and rules.goods[item].icon=="":rules.goods[item].icon=extras[item]
func text(key):
 return g.texts.text("panel/"+key,key)
func reset():
 profile_effect=0
 slot=-1
 cursor=0
 picking=false
 notice=""
 bag_index=0
 category=0
 recipient=0
 bag_target=false
 shop_sale=false
 confirming=false
 amount=1
func count(name):
 for i in 2:
  if name==b.db.items[i].name:return int(b.state.bag[i])
 return int(b.state.loot.get(name,0))
func product(name):
 return rules.goods.get(name,{"name":name,"price":0,"kind":0,"id":0,"occasion":3,"sell":false,"description":"","icon":""})
func stock(selling=false):
 var labels=b.state.loot.keys()
 for item in b.db.items:
  if item.name not in labels:labels.append(item.name)
 var list=[]
 for name in labels:
  if count(name)<=0:continue
  var r=product(name)
  if selling:
   if not r.sell:continue
  elif category!=0:
   var type=2 if r.kind!=0 else (1 if str(int(r.id)) in b.db.remedies or name=="英雄之书" else 3)
   if category!=type:continue
  list.append(r)
 if sorting:list.sort_custom(func(x,y):return x.name<y.name)
 else:list.sort_custom(func(x,y):return x.kind*10000+x.id<y.kind*10000+y.id)
 if not selling and category==0 and not sorting:
  var hero=list.find_custom(func(r):return r.name=="英雄之书")
  if hero>0:list.push_front(list.pop_at(hero))
 return list
func actor(i):
 var a=b.stats(i)
 b.ai.db=b.db
 b.ai.init_unit(a)
 var v=b.state.get("vitals",{}).get(str(int(a.id)),[])
 if not v.is_empty():
  if v.size()>2:a.effects.merge(v[2],true)
  b.ai.recalc(a)
  a.hp=mini(v[0],a.maxhp)
  a.sp=mini(v[1],a.maxsp)
 return a
func gear(i,n):
 var id=str(b.members()[i])
 var base=b.db.heroes[id]
 if n==0:return b.stats(i).weapon
 var name=b.state.equip[i].get(str(n-1))
 if name!=null:return name
 for r in base.armor:
  if int(product(r.name).get("gear",{}).get("kind",-1))==n-1:return r.name
 return ""
func eligible(i,n,r):
 var c=rules.classes[str(b.members()[i])]
 if c.fixed[n]:return false
 if r.name=="":return n>0
 if n==0:return r.kind==1 and float(r.id) in c.weapon and b.db.heroes[str(b.members()[i])].weapons.any(func(w):return w.name==r.name)
 return r.kind==2 and float(r.id) in c.armor and r.gear.kind==n-1 and product(r.name).gear.auto_state_id==0
func choices(i,n):
 var out=[]
 if n>0 and gear(i,n)!="" and eligible(i,n,product("")):out.append(product(""))
 for name in b.state.loot:
  if count(name)>0 and gear(i,n)!=name and eligible(i,n,product(name)):out.append(product(name))
 return out
func preview(i,n,r):
 if not eligible(i,n,r):return b.stats(i)
 var overrides=b.state.equip[i].duplicate()
 if n>0:overrides[str(n-1)]=r.name
 var w=-1
 if n==0:w=b.db.heroes[str(b.members()[i])].weapons.find_custom(func(obj):return obj.name==r.name)
 return b.stats(i,overrides,w)
func swap(i,n,r):
 var before=gear(i,n)
 if before==r.name or not eligible(i,n,r) or (r.name!="" and count(r.name)<=0):return false
 if before!="" and count(before)>=b.item_limit():return false
 if r.name!="":b.gain(r.name,-1)
 if before!="":b.gain(before,1)
 if n==0:
  b.state.gear[i]=b.db.heroes[str(b.members()[i])].weapons.find_custom(func(w):return w.name==r.name)
  b.state.owned[i]=true
 else:b.state.equip[i][str(n-1)]=r.name
 g.effect("equip_se")
 return true
func panel_input(k,step,ok):
 if k==KEY_ESCAPE:
  if picking:picking=false
  elif slot>=0:slot=-1
  else:g.mode="field"
  return
 notice=""
 if k==KEY_TAB:
  profile_effect=0
  b.sheet=posmod(b.sheet+1,b.members().size())
  picking=false
  return
 if slot<0:
  if ok and k!=KEY_E:slot=0
  elif k==KEY_E and g.stage>=2:
   var alt=b.db.heroes[str(b.members()[b.sheet])].weapons[1-int(b.state.gear[b.sheet])]
   if not swap(b.sheet,0,product(alt.name)):notice=text("no_gear")
  elif step:profile_effect=move_effect(actor(b.sheet),profile_effect,k,step)
  return
 if not picking:
  slot=posmod(slot+step,5)
  if ok:
   cursor=0
   picking=not choices(b.sheet,slot).is_empty()
   if not picking:notice=text("no_gear")
  return
 var list=choices(b.sheet,slot)
 if list.is_empty():
  picking=false
  return
 cursor=posmod(cursor+step,list.size())
 if ok:
  if swap(b.sheet,slot,list[cursor]):picking=false
  else:notice=text("no_space")
func draw_panel(h):
 var ui=h.moon
 var i=b.sheet
 var a=actor(i)
 if slot<0:
  ui.title(g.texts.ui("party"),"",notice,-1)
  for j in b.members().size():
   var x=1200-(b.members().size()-j)*157
   b.ring.label(h,g.texts.unit(actor(j)),x,76,150,18,h.GOLD if i==j else h.DIM)
   if i==j:h.rule(x,87,118)
  profile_effect=profile(h,a,i,b.members().size(),profile_effect)
  return
 ui.title(g.texts.ui("party"),g.texts.unit(a)+"     Lv. %d     经验值   %d"%[a.level,b.xp_for(a.id)],text("equip_help"),450)
 var list=choices(i,slot)
 var st=int(cursor/8)*8 if picking else 0
 for j in 5:
  var name=gear(i,j)
  ui.row(70,145+61*j,357,text("slot"+str(j)),j==slot,g.texts.item(name) if name!="" else text("empty"),product(name).icon,50)
 if not picking:ui.fit(notice,93,554,317,17,h.GOLD)
 var item=product(gear(i,slot))
 var after=b.stats(i)
 if picking and cursor<list.size():
  item=list[cursor]
  after=preview(i,slot,item)
 h.box(704,136,1,449,Color("d0a77466"))
 ui.fit("可替换装备",493,160,172,19,h.GOLD)
 h.rule(492,175,192)
 if list.size()>8:ui.fit("%d/%d"%[st/8+1,ceili(list.size()/8.)],640,160,52,14,h.DIM)
 for j in range(st,mini(st+8,list.size())):
  var r=list[j]
  ui.row(472,184+49*(j-st),228,g.texts.item(r.name) if r.name!="" else text("remove"),picking and cursor==j,"",r.icon)
 if item.icon!="":h.art(item.icon,729,137,84,84)
 ui.fit(g.texts.item(item.name) if item.name!="" else text("empty"),829 if item.icon!="" else 731,185,349,23,h.GOLD)
 ui.body(g.texts.product(item,"description"),731,253,449,17,5)
 for j in 8:
  var key=["atk","pdef","mdef","eva","str","dex","agi","int"][j]
  var x=730+j%2*235
  var y=396+int(j/2)*45
  h.txt(x,y,text(key),16,h.DIM)
  h.txt(x+55,y,"%d → %d"%[b.stats(i)[key],after[key]],17,h.GOLD if after[key]!=b.stats(i)[key] else h.PAPER)
func use_item(r):
 if r.name=="英雄之书":
  b.open_book()
  b.book_choice=0
  return
 var dish=g.sys.db.recipes.find_custom(func(x):return x.name==r.name)
 if dish>=0 and g.sys.db.recipes[dish].stat>0:
  g.sys.eat(dish,recipient)
  notice=g.sys.note
  return
 var obj=b.db.remedies.get(str(int(r.id)))
 if obj==null or r.kind!=0 or int(r.occasion) not in [0,2]:
  notice=text("unusable")
  return
 var changed=false
 var user=actor(recipient)
 for j in b.members().size():
  if j!=recipient and int(obj.scope) not in [4,6]:continue
  var target=actor(j)
  if (target.hp<=0)!=(int(obj.scope) in [5,6]):continue
  var delta=b.F.remedy(user,target,obj,b.F.elements(target,obj.element_set,b.db.states))
  var hp=clampi(target.hp+delta[0],0,target.maxhp)
  var sp=clampi(target.sp+delta[1],0,target.maxsp)
  var cleared=false
  for status in obj.minus_state_set:
   if target.effects.erase(str(int(status))):cleared=true
  if hp==target.hp and sp==target.sp and not cleared:continue
  target.hp=hp
  target.sp=sp
  if hp>0:target.effects.erase("1")
  b.remember_unit(target)
  changed=true
 if not changed:
  g.effect("buzzer_se")
  notice=text("no_effect")
  return
 b.gain(r.name,-1,r.id)
 g.effect("item_restore" if int(r.id) in [7,8] else "item_recover")
 notice=text("used")+g.texts.item(r.name)
func target_rect(i):
 return Rect2(365,266+i*67,550,55)

func selected_item(battle):
 return b.remedies()[b.cursor][0] if battle else stock()[bag_index]

func party_item(battle):
 var r=selected_item(battle)
 return int(b.db.remedies.get(str(int(r.id)),{}).get("scope",0)) in [4,6]

func target_draw(h,battle):
 var all_party=party_item(battle)
 var count=b.state.team.size() if battle else b.members().size()
 var selected=b.recipient if battle else recipient
 h.box(0,0,1280,720,Color("090d1d9b"))
 b.ring.decor.panel(h,329,168,622,183+67*count,true)
 h.moon.fit(g.texts.ui("item_party" if all_party else "item_recipient"),382,217,230,24,h.GOLD)
 h.moon.fit(g.texts.item(selected_item(battle).name),626,217,272,20,h.PAPER)
 h.rule(375,238,530)
 for i in count:
  var a=b.state.team[i] if battle else actor(i)
  var rect=target_rect(i)
  var y=rect.position.y
  if all_party or i==selected:h.skin.ribbon(365,y,550,55,h.skin.red,true)
  b.ring.face(h,a,Vector2(409,y+27),23)
  h.moon.fit(g.texts.unit(a),451,y+34,165,20,h.PAPER)
  h.moon.fit("体力 %d/%d    灵力 %d/%d"%[a.hp,a.maxhp,a.sp,a.maxsp],625,y+34,264,17,h.PAPER)
 var message=""
 if battle and g.logtext==g.texts.text("log/target_invalid"):message=g.logtext
 h.moon.fit(message,391,302+67*count,509,16,h.PAPER)

func target_click(pos,battle):
 for i in (b.state.team.size() if battle else b.members().size()):
  if target_rect(i).has_point(pos):
   if battle:b.recipient=i
   else:recipient=i
   g.player_key(KEY_ENTER)
   return

func can_target(r):
 return r.kind==0 and r.name!="英雄之书" and int(r.occasion) in [0,2] and (b.db.remedies.has(str(int(r.id))) or g.sys.db.recipes.any(func(x):return x.name==r.name and x.stat>0))

func bag_input(k,step,ok):
 var list=stock()
 if bag_target and not ok and k!=KEY_ESCAPE and party_item(false):return
 if k==KEY_ESCAPE:
  if bag_target:bag_target=false
  else:g.mode="field"
  return
 if k in [KEY_Q,KEY_R] or (bag_target and step):
  var direction=step if step else (1 if k==KEY_R else -1)
  recipient=posmod(recipient+direction,b.members().size())
  notice=""
  return
 if not bag_target and (k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB]):
  if k==KEY_TAB:sorting=not sorting
  else:category=posmod(category+step,4)
  bag_index=0
  notice=""
  return
 if list.is_empty():return
 bag_index=posmod(bag_index+step,list.size())
 if step:notice=""
 if not ok:return
 var r=list[bag_index]
 if r.kind!=0:
  b.sheet=recipient
  slot=0 if r.kind==1 else int(r.gear.kind)+1
  var match_row=choices(recipient,slot).find_custom(func(x):return x.name==r.name)
  if match_row<0:
   slot=-1
   notice=text("no_gear")
   return
  cursor=match_row
  picking=true
  g.field_menu.from_bag=true
  g.mode="panel"
  return
 if not bag_target and can_target(r):
  bag_target=true
  return
 use_item(r)
 bag_target=false
 bag_index=clampi(bag_index,0,maxi(0,stock().size()-1))
func bag_draw(h):
 var ui=h.moon
 var list=stock()
 ui.title(g.texts.menu("sidebar",0).get_slice(":",0),text("boxes")+"  %d     ·     "%b.state.opened.size()+g.texts.ui("money",{"amount":int(b.state.gold)}),text("bag_help"),556)
 for i in 4:
  if i==category and g.field_menu.focus==g.field_menu.GROUPS:h.skin.ribbon(80+i*111,129,103,36,h.skin.red,true)
  h.txt(95+i*111,154,text("group"+str(i)),18,h.GOLD if i==category else h.DIM)
 if list.is_empty():
  h.txt(120,231,text("none"),19,h.DIM)
  return
 bag_index=clampi(bag_index,0,list.size()-1)
 var first=int(bag_index/9)*9
 for n in range(first,mini(first+9,list.size())):
  var r=list[n]
  ui.row(73,175+(n-first)*46,456,g.texts.item(r.name),n==bag_index and g.field_menu.focus==g.field_menu.CONTENT,"× %d"%count(r.name),r.icon)
 var sel=list[bag_index]
 h.art(sel.icon,608,141,47,47)
 ui.fit(g.texts.item(sel.name),674,177,465,24,h.GOLD)
 ui.body(g.texts.product(sel,"description"),611,226,554,18,4)
 for n in (b.members().size() if can_target(sel) else 0):
  var m=actor(n)
  var y=334+62*n
  ui.row(591,y,606,g.texts.unit(m),recipient==n,"体力 %d/%d    灵力 %d/%d"%[m.hp,m.maxhp,m.sp,m.maxsp],"",49)
 ui.fit(notice if notice!="" else (text("battle_only") if sel.occasion==1 else ""),613,580,541,17,h.GOLD)
 if bag_target:target_draw(h,false)

func store_key(r):
 return "%s/%d/%d"%[g.town.seller,r.kind,r.id]
func remaining(r):
 var s=b.state
 var initial=int(r.get("stock",0))
 var copies=0
 for rows in g.town.db.stores.values():
  if rows.any(func(a):return a.name==r.name):copies+=1
 if copies==1 and g.town.goods().any(func(a):return a.name==r.name):initial=int(s.shops.get(r.name,initial))
 return int(s.get("store_stock",{}).get(store_key(r),initial))
func wares():
 if shop_sale:return stock(true)
 var rows=g.town.goods().duplicate()
 for name in b.state.get("resale",{}).get(g.town.seller,[]):
  var r=product(name)
  if remaining(r)>0:rows.append(r)
 return rows
func limit(r):
 if shop_sale:return count(r.name)
 var n=b.item_limit()-count(r.name)
 if r.price>0:n=mini(n,int(b.state.gold/r.price))
 if remaining(r)>=0:n=mini(n,remaining(r))
 return maxi(n,0)
func shop_input(k,step,ok):
 var t=g.town
 var s=b.state
 var approved=confirming
 if confirming:
  if step:confirm_yes=not confirm_yes
  if not ok:return
  confirming=false
  if not confirm_yes:return
 if k==KEY_TAB:
  shop_sale=not shop_sale
  t.cursor=0
  amount=1
  t.message=""
  return
 if k in [KEY_Q,KEY_R]:t.buyer=posmod(t.buyer+(1 if k==KEY_R else -1),b.members().size())
 var list=wares()
 if list.is_empty():return
 if step:t.message=""
 if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
  t.cursor=posmod(t.cursor+step,list.size())
  amount=1
 var r=list[t.cursor]
 if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:amount=clampi(amount+step,1,maxi(1,limit(r)))
 if not ok:return
 if amount>limit(r):
  g.effect("buzzer_se")
  t.message=g.texts.text("shop/sold" if remaining(r)==0 else ("shop/poor" if s.gold<r.price*amount else "shop/limit"))
  return
 if not shop_sale and not approved:
  t.message=""
  confirming=true
  confirm_yes=true
  g.effect("decision_se")
  return
 var delta=-amount if shop_sale else amount
 var price=int(r.price/2) if shop_sale else r.price
 if shop_sale and s.gold+amount*price>9999999:
  t.message=text("gold_limit")
  return
 var base=t.goods().filter(func(row):return row.name==r.name)
 var qty=remaining(base[0] if not base.is_empty() else r)
 b.gain(r.name,delta,int(r.id) if r.kind==0 else 0)
 b.gain_gold(-delta*price)
 if qty>=0:
  if not s.has("store_stock"):s.store_stock={}
  s.store_stock[store_key(r)]=mini(b.item_limit(),qty-delta)
  if not base.is_empty():s.shops[r.name]=s.store_stock[store_key(r)]
 if shop_sale and base.is_empty():
  if not s.has("resale"):s.resale={}
  if not s.resale.has(t.seller):s.resale[t.seller]=[]
  if r.name not in s.resale[t.seller]:s.resale[t.seller].append(r.name)
 t.message=text("sold" if shop_sale else "bought")+g.texts.item(r.name)+" × %d"%amount
 g.effect("shop_se")
 amount=1
 t.cursor=clampi(t.cursor,0,maxi(0,wares().size()-1))
var product_art
var preview_icon=""
var preview_texture

func shop_picture(h,icon,center,size):
 if icon=="":return
 if product_art==null:product_art=JSON.parse_string(FileAccess.get_file_as_string("res://art/ink/products.json"))
 if not product_art.has(icon):return
 if preview_icon!=icon:
  var im=Image.new()
  if im.load_svg_from_string(product_art[icon],2.)!=OK:return
  im=im.get_region(im.get_used_rect())
  im.generate_mipmaps()
  preview_texture=ImageTexture.create_from_image(im)
  preview_icon=icon
 var extent=preview_texture.get_size()
 extent*=size/maxf(extent.x,extent.y)
 h.draw_texture_rect(preview_texture,Rect2(center-extent*.5,extent),false)

func shop_draw(h):
 var ui=h.moon
 var t=g.town
 var list=wares()
 var s=b.state
 ui.title(g.texts.text("ui/stall_"+t.seller,g.texts.location(g.map_id,g.m.name)),text("sell" if shop_sale else "buy")+"     ·     "+g.texts.message("shop/gold",{"amount":int(s.gold)}),text("shop_help"),595)
 if list.is_empty():
  h.txt(104,195,text("none"),20,h.DIM)
  ui.fit(t.message,660,570,493,20,h.GOLD)
  return
 var first=int(t.cursor/10)*10
 for j in range(first,mini(first+10,list.size())):
  var r=list[j]
  var qty=count(r.name) if shop_sale else remaining(r)
  var price=int(r.price/2) if shop_sale else r.price
  ui.row(72,130+46*(j-first),499,g.texts.product(r),t.cursor==j,"%d     ·     "%price+(("×%d" if shop_sale else "剩%d")%qty if qty>=0 else "∞"),r.icon)
 var item=list[t.cursor]
 var cost=int(item.price/2) if shop_sale else item.price
 ui.fit(g.texts.product(item),647,166,337,24,h.GOLD)
 h.txt(1020,164,text("have")+"  %d"%count(item.name),18,h.DIM)
 ui.body(g.texts.product(item,"description"),647,209,519,18,4)
 if item.kind==2:
  var n=int(item.gear.kind)+1
  ui.fit(g.texts.unit(b.stats(t.buyer))+"    ·    "+g.texts.item(gear(t.buyer,n)),647,323,505,17,h.GOLD)
  shop_picture(h,item.icon,Vector2(726,407),142.)
  ui.comparison(b.stats(t.buyer),preview(t.buyer,n,item),822,365)
 else:
  shop_picture(h,item.icon,Vector2(907,379),194.)
 h.rule(643,491,527)
 h.txt(649,529,"‹     %d     ›      ×     %d      =      %d"%[amount,cost,cost*amount],21)
 ui.fit(t.message,650,578,514,18,h.GOLD)
 if confirming:
  h.box(0,0,1280,720,Color("06071caa"))
  ui.plate(405,248,470,224,true)
  ui.fit(g.texts.product(item)+"   × %d"%amount,447,306,388,24,h.GOLD)
  h.rule(447,327,386)
  h.txt(447,365,"合计   %d 金币"%(cost*amount),21,h.PAPER)
  for j in 2:
   var x=443+206*j
   var active=confirm_yes==(j==0)
   h.skin.frame(x,393,188,49,h.skin.rose if active else h.skin.jade,9,active)
   h.draw_string(h.font,Vector2(x,425),"确认购买" if j==0 else "取消",HORIZONTAL_ALIGNMENT_CENTER,188,20,Color("321834") if active else h.PAPER)
# MOD 286, 289. Use the entire party before awarding experience.
func check_boss_titles():
 var s=b.state
 if not s.get("flags",{}).get("200",0):return
 s.flags["200"]=0
 if s.team.is_empty():return
 var levels=0
 for member in s.team:levels+=int(member.level)
 var avg=int(levels/s.team.size())
 for enemy in s.foes:
  if enemy.get("hidden",false):continue
  match int(enemy.id):
   13:
    if avg<7:award("31")
   22:
    if avg<11:award("33")
func award(id):
 var s=b.state
 if not s.has("titles"):s.titles={}
 if s.titles.has(id):return
 var gift=rules.prizes.get(id,[])
 if gift.is_empty():return
 var n=int(gift[1])
 s.titles[id]=true
 match gift[0]:
  "ASSIST_ROLE_ID":
   if not s.has("unlocked_assists"):s.unlocked_assists={}
   s.unlocked_assists[str(n)]=true
  "LEVEL_UP_POINT":
   for k in ["303","304"]:s.variables[k]=s.variables.get(k,0)+n
  "TALENT_POINT":
   if not s.has("tp"):s.tp={}
   for k in ["3","4"]:s.tp[k]=s.tp.get(k,0)+n
  "ARMOR_ID":
   var name=g.saves.catalog.get("Armors/"+str(n),"")
   if name=="":
    s.titles.erase(id)
    return
   b.gain(name,int(gift[2]))
  "ITEM_ID":b.gain(g.saves.catalog["Items/"+str(n)],int(gift[2]),n)
  "GOLD":b.gain_gold(n)
  _:
   s.titles.erase(id)
   return
 g.notice=text("earned")+g.texts.text("title/"+id+"/name",id)
 g.until=g.clock+3.
func reward_text(id):
 var gift=rules.prizes.get(id,[])
 if gift.is_empty():return ""
 var n=int(gift[1])
 match gift[0]:
  "ITEM_ID","ARMOR_ID":
   var key=("Items/" if gift[0]=="ITEM_ID" else "Armors/")+str(n)
   return g.texts.item(g.saves.catalog.get(key,str(n)))+" × %d"%gift[2]
  "ASSIST_ROLE_ID":return text("aid")+g.texts.text("assist/%d/name"%n,str(n))
  "TALENT_POINT","GOLD","LEVEL_UP_POINT":return text(gift[0])+"  +%d"%n
 return ""
func bestiary():
 var out=[]
 var found={}
 for group in b.db.groups.values():
  for e in group:
   var key=str(int(e.id))
   if not found.has(key):found[key]=e
 for id in rules.book_order:
  var key=str(int(id))
  if found.has(key) and book_rank(id)>0:out.append(found[key])
 return out
func book_rank(id):
 var s=b.state
 var key=str(int(id))
 return maxi(int(s.get("enemy_info",{}).get(key,0)),int(s.get("beasts",{}).get(key,0)>0))
func record_victory():
 var s=b.state
 if not s.has("beasts"):s.beasts={}
 if not s.has("enemy_info"):s.enemy_info={}
 for e in s.foes:
  if e.get("hidden",false):continue
  var key=str(int(e.id))
  s.beasts[key]=s.beasts.get(key,0)+1
  s.enemy_info[key]=maxi(1,book_rank(e.id))
func global_seen():
 var total=0
 for i in int(rules.book_total):
  if book_rank(rules.book_order[i]):total+=1
 return total
func journal():
 var history=b.state.get("seen_lines",{})
 var result=[]
 for id in history:
  if not review(id).is_empty():result.append(id)
 return result
func remember(id,key):
 if key=="" or not g.data.book.has(id):return
 var n=g.texts.commands.get(id,[]).find_custom(func(value):return int(value)==int(key.get_file()))
 if n<0 or n>=g.data.book[id].size():return
 if not b.state.has("seen_lines"):b.state.seen_lines={}
 var history=b.state.seen_lines
 if not history.has(id):history[id]=[]
 if n not in history[id]:history[id].append(n)
func review(id):
 var lines=[]
 for n in b.state.get("seen_lines",{}).get(id,[]):
  if int(n)>=0 and int(n)<g.data.book.get(id,[]).size():lines.append(g.data.book[id][int(n)])
 return lines
func review_key(id,i):
 return g.texts.book_id(id,int(b.state.seen_lines[id][i]))
func teach(index,actor):
 var s=b.state
 var t=g.sys.db.talents[index]
 var id=str(b.members()[actor])
 if not s.has("talents"):s.talents={}
 if not s.talents.has(id):s.talents[id]={}
 var learned=s.talents[id]
 if g.lessons.db.trees[t[0]]!=actor+1 or s.get("tp",{}).get(id,0)<=0:return false
 if learned.get(t[1],0)>=t[3]:return false
 var spent=0
 for r in g.sys.db.talents:
  if r[0]==t[0]:spent+=learned.get(r[1],0)
 if spent<g.lessons.db.levels[t[0]][int(t[2])-1]:return false
 for key in rules.prereq[t[1]]:
  if learned.get(key,0)<rules.prereq[t[1]][key]:return false
 learned[t[1]]=learned.get(t[1],0)+1
 s.tp[id]-=1
 return true
func field_spell(skill):
 return int(skill.occasion) in [0,2] and int(skill.scope) in [3,5]

func skill_use(i,n,target):
 var a=actor(i)
 if n==a.skills.size() and i==0 and a.level>=2:
  if a.hp<=0 or b.ai.restriction(a)>0:return text("unusable")
  if a.sp<b.db.spark.cost:return g.texts.text("log/low_sp")
  var count_made=b.spark_quantity()
  if count_made<=0:return g.texts.text("log/spark_full")
  b.gain(b.db.spark.name,count_made)
  a.sp-=b.db.spark.cost
  b.remember_unit(a)
  g.effect("decision_se")
  return g.texts.message("log/spark_made",{"count":int(count_made)})
 if n>=a.skills.size():return text("unusable")
 var skill=b.db.skills[str(int(a.skills[n]))]
 if not field_spell(skill):return text("battle_only")
 var target_unit=a if i==target else actor(target)
 var cost=b.cost(skill,a)
 if a.hp<=0 or b.ai.restriction(a)>0:return text("unusable")
 if cost>a.sp:return g.texts.text("log/low_sp")
 if (target_unit.hp==0)!=(skill.scope==5):return text("no_effect")
 var delta=b.F.resolve(a,target_unit,skill,b.skill_base(a,target_unit,skill,a.level),b.db,{})
 if delta==null:return text("no_effect")
 var hp=clampi(target_unit.hp-roundi(delta),1,target_unit.maxhp)
 var changed=hp!=target_unit.hp
 for state_id in skill.minus_state_set:
  if target_unit.effects.erase(str(int(state_id))):changed=true
 if not changed:return text("no_effect")
 a.sp-=cost
 target_unit.hp=hp
 b.remember_unit(a)
 b.remember_unit(target_unit)
 if skill.common_event_id==25:b.state.variables["94"]=b.state.variables.get("94",0)+1
 g.effect("decision_se")
 return text("used")+g.texts.skill(skill.id,skill.name)

func pointer(pos):
 if g.mode=="bag" and bag_target:
  target_click(pos,false)
  return true
 if g.mode=="systems":
  var menu=g.sys
  if menu.tab=="图鉴收集" and menu.book_skill>=0:
   for i in menu.book_skills().size():
    if Rect2(73,130+i*46,485,43).has_point(pos):menu.book_skill=i
   return true
  var settings=menu.tab=="系统管理"
  var capacity=11 if settings else 10
  var first=int(menu.index/capacity)*capacity
  for j in range(first,mini(first+capacity,menu.rows().size())):
   if Rect2(73,130+(42 if settings else 46)*(j-first),485,39 if settings else 43).has_point(pos):
    if menu.tab=="能力增强" and pos.x>=409 and pos.x<=531:
     menu.index=j
     g.player_key(KEY_LEFT if pos.x<470 else KEY_RIGHT)
    elif j==menu.index:g.player_key(KEY_ENTER)
    else:
     menu.index=j
     menu.quantity=1
     menu.note=""
    break
  return true
 if g.mode=="bag" and not b.state.get("book_flow",{}).has("prompt"):
  var first=int(bag_index/9)*9
  for j in range(first,mini(first+9,stock().size())):
   if Rect2(73,175+46*(j-first),456,43).has_point(pos):
    if j==bag_index and not bag_target:g.player_key(KEY_ENTER)
    else:
     bag_target=false
     bag_index=j
     notice=""
    return true
  if stock().is_empty() or not can_target(stock()[bag_index]):return true
  for j in b.members().size():
   if Rect2(591,334+62*j,606,49).has_point(pos):
    recipient=j
    if bag_target:g.player_key(KEY_ENTER)
    return true
  return true
 if g.mode=="panel":
  if slot<0:
   for j in b.members().size():
    if Rect2(1200-(b.members().size()-j)*157,48,152,45).has_point(pos):
     b.sheet=j
     profile_effect=0
     return true
   if Rect2(70,110,1140,510).has_point(pos):g.player_key(KEY_ENTER)
  else:
   for j in 5:
    if Rect2(70,145+61*j,357,50).has_point(pos):
     picking=false
     slot=j
     g.player_key(KEY_ENTER)
     return true
   var first=int(cursor/8)*8 if picking else 0
   for j in range(first,mini(first+8,choices(b.sheet,slot).size())):
    if Rect2(472,184+49*(j-first),228,43).has_point(pos):
     if picking and j==cursor:g.player_key(KEY_ENTER)
     else:
      picking=true
      cursor=j
     return true
  return true
 if g.mode=="shop":
  if confirming:
   for j in 2:
    if Rect2(443+206*j,393,188,49).has_point(pos):
     confirm_yes=j==0
     g.player_key(KEY_ENTER)
     break
   return true
  var t=g.town
  var first=int(t.cursor/10)*10
  for j in range(first,mini(first+10,wares().size())):
   if Rect2(72,130+46*(j-first),499,43).has_point(pos):
    if j==t.cursor:g.player_key(KEY_ENTER)
    else:
     t.cursor=j
     amount=1
     t.message=""
    break
  return true
 if g.mode=="battle" and g.events.scene=="":
  b.ring.click(pos)
  return true
 return false

func attributes(h,a):
 var crit=b.F.critical(a,{"effects":{}},null,b.db)
 var elements=[]
 var special=[]
 var races=[]
 for n in a.element_set:
  if n>=1 and n<=8:elements.append(rules.elements[int(n)])
  elif n>=9 and n<=16:special.append(rules.elements[int(n)])
 for n in range(9,17):
  if b.F.element_rate(a,n,b.db.states) in [150,200]:races.append(rules.elements[n])
 var weight=0.
 for pair in a.hits:weight+=pair[1]
 var values=["%.2f%%"%crit[0],"%.2f倍"%crit[1],("、".join(elements) if elements else text("nil"))+"/%dHits"%a.hits.size(),"、".join(special) if special else text("nil"),"%.2f倍"%(weight/(10.*maxi(1,a.hits.size()))),"、".join(races) if races else text("nil")]
 var keys=["critical","multiplier","attack_element","favored","boost","race"]
 for i in keys.size():
  var y=347+i*29
  b.ring.label(h,text(keys[i]),110,y,135,17,ROUGE)
  b.ring.label(h,values[i],255,y,167,17,INK)
 element_chart(h,a,Vector2(596,410))

func element_chart(h,a,center,dark=false):
 b.ring.bold_font(h)
 var ink=Color("293349")
 var gold=Color("ffedb6")
 h.draw_circle(center,72,ink)
 for r in [34,67,71]:h.draw_arc(center,r,0,TAU,96,Color(gold,.58),1,true)
 h.draw_circle(center,29,gold)
 var half=PackedVector2Array()
 for j in 49:half.append(center+Vector2.UP.rotated(PI*j/48.)*29)
 h.draw_colored_polygon(half,ink)
 for sign in [-1,1]:
  var p=center+Vector2.DOWN*sign*14.5
  h.draw_circle(p,14.5,ink if sign>0 else gold)
  h.draw_circle(p,4,gold if sign>0 else ink)
 for j in 8:
  var dir=Vector2.UP.rotated(j*PI/4)
  var side=dir.orthogonal()
  var trigram=[5,0,3,7,2,4,1,6][j]
  for k in 3:
   var mid=center+dir*(42+8*k)
   if trigram & (1<<k):h.draw_line(mid-side*14,mid+side*14,gold,4,true)
   else:
    for sign in [-1,1]:h.draw_line(mid+side*sign*3,mid+side*sign*14,gold,4,true)
  var id=[1,4,2,7,5,8,3,6][j]
  var rate=b.F.element_rate(a,id,b.db.states)
  var color=Color("07665a") if rate<100 else (Color("af2738") if rate>100 else INK)
  if dark:color=Color("86e3cd") if rate<100 else (Color("ff919f") if rate>100 else h.PAPER)
  var pos=center+dir*Vector2(146,86)
  var seal=pos+Vector2(-26,0)
  var pigment=ELEMENT_COLORS[id]
  h.draw_circle(seal,12.5,Color("fff7e0"),true,-1,true)
  h.draw_circle(seal,11.5,pigment,true,-1,true)
  h.draw_arc(seal,12.5,0,TAU,32,Color(pigment,.75),.85,true)
  h.draw_string(b.ring.heavy,seal+Vector2(-11,5.5),rules.elements[id],1,22,15,Color.WHITE)
  h.draw_string(b.ring.heavy,pos+Vector2(-10,6),"%d%%"%rate,0,66,16,color)

# MOD 元素编号顺序。圆印区分属性，数值颜色独立表示耐性。
const ELEMENT_COLORS={
 1:Color("c62d25"), # 火
 2:Color("997006"), # 金
 3:Color("23763c"), # 木
 4:Color("865034"), # 土
 5:Color("1264ac"), # 水
 6:Color("57548d"), # 月
 7:Color("bd5204"), # 日
 8:Color("992983"), # 灵
}
const INK=Color("24283f")
const ROUGE=Color("873145")

func profile_paper(h,a):
 var warm=a.actor and int(a.id) in [1,3]
 var silk=Color("a44446") if warm else Color("286577")
 var light=Color("f1af78") if warm else Color("94cfc8")
 var rect=Rect2(70,110,1140,510)
 h.draw_rect(rect.grow(5),Color("27182e"))
 h.draw_rect(rect.grow(2),Color("edc68a"))
 h.draw_polygon(PackedVector2Array([rect.position,Vector2(1210,110),rect.end,Vector2(70,620)]),PackedColorArray([Color("fff8e9"),Color("ffeccf"),light,Color("fff6d9")]))
 # Folded fan behind the standing portrait, clipped to the sheet.
 var pivot=Vector2(1100,620)
 var fan=PackedVector2Array()
 for j in 11:fan.append(Vector2(798+j*41.2,110))
 for j in range(1,9):fan.append(Vector2(1210,110+j*63.75))
 for j in range(1,9):fan.insert(0,Vector2(798+9*j,110+j*63.75))
 for j in range(1,fan.size()):
  h.draw_colored_polygon(PackedVector2Array([pivot,fan[j-1],fan[j]]),silk.lerp(light,.12+.045*j+(.1 if j%2 else 0.)))
 h.draw_line(Vector2(798,110),Vector2(870,620),Color("c39158"),4,true)
 for r in [145,149,162]:
  h.draw_arc(Vector2(1020,306),r,0,TAU,96,Color("ffedc590"),1.4,true)
 for j in 3:h.draw_line(Vector2(84+j*4,121),Vector2(84+j*4,609),Color("b4845780"),1,true)
 h.draw_rect(rect.grow(-6),Color("9864399a"),false,1.2)
 if a.actor:
  if int(a.id) in [1,2] and not g.hd.is_empty():
   b.ring.face(h,a,Vector2(1020,306),155)
  elif not g.hd.is_empty():h.art("profile_"+a.name.strip_edges()+".png",824,110,386,510)
  else:h.art("profile_"+a.name.strip_edges()+".png",419,110,791,510)
 elif b.ring.cfg.enemy_faces.has(a.img):
  h.art(b.ring.cfg.enemy_faces[a.img][0][0],686,126,659,494)
 else:h.art(a.img,860,185,332,334)

func effect_text(key,value):
 var state=b.db.states[key]
 if value<=0:return state.name
 var opt=state.options
 var amount=str(int(value))
 if "d" in opt:amount=g.texts.text("ring/layers")%value
 elif not ("a" in opt or "s" in opt):amount=g.texts.text("ring/rounds")%value
 return state.name+"（"+amount+"）"

func move_effect(a,current,k,step):
 var total=a.effects.size()
 if total<2:return 0
 if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:return posmod(current+step,total)
 var row=int(current/3)
 var next=posmod(row+step,ceili(total/3.))
 return mini(total-1,next*3+current%3)

func profile(h,a,index,count,selected):
 profile_paper(h,a)
 var pen=b.ring
 var top_y=64 if g.mode=="battle" else 69
 if g.mode=="battle":h.box(543,top_y-25,280,37,Color("17182dcf"))
 if g.mode=="battle":
  h.draw_string(pen.bold_font(h),Vector2(535,top_y),g.texts.text("ring/inspect"),1,210,18,h.PAPER)
 elif g.field_menu.focus==g.field_menu.CONTENT:
  h.draw_string(pen.bold_font(h),Vector2(311,top_y),text("status_keys"),1,410,18,h.PAPER)
 var title=rules.classes[str(int(a.id))].title if a.actor else ""
 pen.label(h,g.texts.unit(a)+"  Lv.%d"%a.level,110,161,388,28,INK)
 if title!="":
  h.draw_colored_polygon(PackedVector2Array([Vector2(814,135),Vector2(959,135),Vector2(945,155),Vector2(959,175),Vector2(814,175)]),Color("62233aea"))
  h.draw_line(Vector2(816,138),Vector2(952,138),h.GOLD,1,true)
  h.draw_line(Vector2(816,172),Vector2(952,172),h.GOLD,1,true)
  h.draw_string(pen.heavy,Vector2(819,162),title,1,120,18,h.PAPER)
 if a.actor:
  var xp=b.xp_for(a.id)
  var left=str(int(b.curve(a.id)[int(a.level)+1]-xp)) if a.level<99 else "—"
  pen.label(h,g.texts.text("ring/exp")+"  %d"%xp,512,160,130,16,INK)
  pen.label(h,g.texts.text("ring/next")+"  "+left,647,160,142,16,INK)
 for j in 2:
  var x=110+j*342
  var v=a.hp if j==0 else a.sp
  var cap=a.maxhp if j==0 else a.maxsp
  var color=Color("d3444f") if j==0 else Color("168ac0")
  pen.label(h,g.texts.text("ring/health" if j==0 else "ring/spirit"),x,204,62,19,ROUGE if j==0 else Color("125379"))
  pen.label(h,"%d / %d"%[v,cap],x+71,204,240,19,INK)
  pen.decor.bar(h,x+4,220,303,v,cap,color)
 for i in 8:
  var k=["atk","pdef","mdef","eva","str","dex","agi","int"][i]
  var x=110+i%4*170
  var y=263+int(i/4)*39
  pen.label(h,text(k),x,y,68,17,ROUGE)
  pen.label(h,str(float(a[k])).trim_suffix(".0"),x+65,y,94,20,INK)
 for y in [309,510]:h.draw_line(Vector2(110,y),Vector2(780,y),Color("ac774eab"),1.3,true)
 attributes(h,a)
 var keys=a.effects.keys()
 if keys.is_empty():
  pen.label(h,g.texts.text("ring/none"),110,572,270,16,INK)
  selected=0
 else:
  selected=posmod(selected,keys.size())
  var first=int(selected/9)*9
  for j in range(first,mini(keys.size(),first+9)):
   var key=keys[j]
   var x=125+j%3*231
   var y=531+int(j%9/3)*32
   if j==selected:
    h.draw_colored_polygon(PackedVector2Array([Vector2(x-18,y-14),Vector2(x+191,y-14),Vector2(x+204,y),Vector2(x+191,y+14),Vector2(x-18,y+14)]),ROUGE)
   pen.marks.draw(h,Vector2(x,y),pen.marks.catalog.get(key,["gem",0]))
   pen.label(h,effect_text(key,a.effects[key]),x+21,y+6,170,16,h.PAPER if j==selected else INK)
  var current=keys[selected]
  var lines=pen.marks.describe(b,current,a.effects[current])
  var top=560-24*lines.size()
  h.box(847,top,354,49+24*lines.size(),Color("1c2135ee"))
  h.rule(853,top,341)
  pen.marks.draw(h,Vector2(870,top+22),pen.marks.catalog.get(current,["gem",0]))
  pen.label(h,effect_text(current,a.effects[current]),891,top+28,220,17,h.GOLD)
  pen.label(h,"%d / %d"%[selected+1,keys.size()],1126,top+28,72,15,h.PAPER)
  for j in lines.size():pen.label(h,lines[j],862,top+54+24*j,326,16,h.PAPER)
 if g.mode=="battle":pen.label(h,"%02d / %02d"%[index+1,count],742,top_y,86,16,h.PAPER)
 return selected

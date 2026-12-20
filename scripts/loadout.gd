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
 rules.goods[b.db.spark.name].icon="res://art/dining/food11.png"
 var extras=JSON.parse_string(FileAccess.get_file_as_string("res://art/ink/loot.json"))
 for item in extras:
  if rules.goods.has(item):rules.goods[item].icon=extras[item]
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
# Weapons use the same per-class records that battle.stats consumes.
func equipment_data(item):
 if item.kind==2:
  var data=item.gear.duplicate()
  data.armor_id=int(item.id)
  return data
 if item.kind==1:
  for hero in b.db.heroes.values():
   for w in hero.weapons:
    if w.id==item.id and w.name==item.name:return w
 return {}

func equipment_stats(data):
 var values=[]
 for key in ["atk","pdef","mdef","eva","str","dex","agi","int"]:
  var value=int(data.get(key+"_plus" if key in ["str","dex","agi","int"] else key,0))
  if value:values.append([key,value])
 return values

func equipment_effects(data):
 var lines=[]
 for n in data.get("element_set",[]):
  var id=int(n)
  if id<=0 or id>=rules.elements.size():continue
  var name=rules.elements[id]
  if id<=8:lines.append("普攻附带"+name+"属性")
  elif id<=16:lines.append("对"+name+"特效")
  else:lines.append("普攻"+name)
 for n in data.get("guard_element_set",[]):
  if n>0 and n<rules.elements.size():lines.append(rules.elements[int(n)]+"属性伤害减半")
 for key in ["guard_state_set","plus_state_set","minus_state_set","auto_state_id"]:
  var ids=[data.get(key,0)] if key=="auto_state_id" else data.get(key,[])
  for n in ids:
   if n<=0:continue
   var state=b.db.states.get(str(int(n)),{})
   var prefix={"guard_state_set":"免疫","plus_state_set":"普攻附加","minus_state_set":"普攻解除","auto_state_id":"常驻"}
   lines.append(prefix[key]+state.get("name","状态 "+str(int(n))))
 var periodic=preload("res://scripts/gear_events.gd").hint(data.get("armor_id",0))
 if periodic!="":lines.append(periodic)
 return "  ·  ".join(lines)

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
 if n!=0 and c.fixed[n]:return false
 if r.name=="":return true
 if n==0:return r.kind==1 and float(r.id) in c.weapon and b.db.heroes[str(b.members()[i])].weapons.any(func(w):return w.name==r.name)
 return r.kind==2 and (r.id==80 or float(r.id) in c.armor) and r.gear.kind==n-1 and product(r.name).gear.auto_state_id==0
func choices(i,n):
 var out=[]
 if gear(i,n)!="" and eligible(i,n,product("")):out.append(product(""))
 for name in b.state.loot:
  if count(name)>0 and gear(i,n)!=name and eligible(i,n,product(name)):out.append(product(name))
 return out
func preview(i,n,r):
 if not eligible(i,n,r):return b.stats(i)
 var overrides=b.state.equip[i].duplicate()
 if n>0:overrides[str(n-1)]=r.name
 var w=null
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
   var alternatives=choices(b.sheet,0).filter(func(r):return r.name!="")
   if alternatives.is_empty() or not swap(b.sheet,0,alternatives[0]):notice=text("no_gear")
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
  if j==slot and picking:h.box(75,146+61*j,347,48,Color("275364aa"))
  ui.row(70,145+61*j,357,text("slot"+str(j)),j==slot and not picking,g.texts.item(name) if name!="" else text("empty"),product(name).icon,50)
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
 var effects=equipment_effects(equipment_data(item))
 ui.body(g.texts.product(item,"description"),731,253,449,17,5 if effects=="" else 4)
 if effects!="":ui.fit(effects,731,355,449,17,h.GOLD)
 for j in 8:
  var key=["atk","pdef","mdef","eva","str","dex","agi","int"][j]
  var x=730+j%2*235
  var y=396+int(j/2)*45
  ui.change(x,y,217,text(key),int(a[key]),int(after[key]))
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
  for stat in 2:
   var x=619+stat*140
   var current=a.hp if stat==0 else a.sp
   var maximum=a.maxhp if stat==0 else a.maxsp
   var tint=Color("ff796c") if stat==0 else Color("5bceef")
   b.ring.decor.vital_bar(h,Vector2(x,y+16),120,current,maximum,tint)
   h.moon.fit(g.texts.text("ring/health" if stat==0 else "ring/spirit"),x,y+41,32,15,tint.lightened(.4))
   h.draw_string(h.font,Vector2(x+32,y+41),"%d / %d"%[current,maximum],2,88,15,h.PAPER)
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
 var hints="↑↓ 选择物品    ←→ 切换分类    Tab 排序    Q/R 切换角色    Enter 确认    Esc 返回"
 if bag_target:hints="↑↓ 选择角色    Enter 使用    Esc 取消"
 ui.title(g.texts.menu("sidebar",0).get_slice(":",0),text("boxes")+"  %d     ·     "%b.state.opened.size()+g.texts.ui("money",{"amount":int(b.state.gold)}),hints,556)
 for i in 4:
  if i==category and g.field_menu.focus==g.field_menu.GROUPS:h.skin.ribbon(80+i*111,129,103,36,h.skin.red,true)
  h.txt(95+i*111,154,text("group"+str(i)),18,h.GOLD if i==category else h.DIM)
 if list.is_empty():
  h.txt(120,231,text("none"),19,h.DIM)
  ui.empty_state("暂无物品","切换分类可查看其他物资。",Vector2(892,352))
  return
 bag_index=clampi(bag_index,0,list.size()-1)
 var first=int(bag_index/9)*9
 for n in range(first,mini(first+9,list.size())):
  var r=list[n]
  ui.row(73,175+(n-first)*46,456,g.texts.item(r.name),n==bag_index and g.field_menu.focus==g.field_menu.CONTENT,"× %d"%count(r.name),r.icon)
 var sel=list[bag_index]
 if list.size()>9:ui.fit("%d / %d"%[bag_index+1,list.size()],442,633,88,15,h.DIM)
 h.skin.glow(651,173,57,Color("70adcb80"))
 h.art(sel.icon,618,141,66,66)
 ui.fit(g.texts.item(sel.name),710,172,337,25,h.GOLD)
 var kind=2 if sel.kind!=0 else (1 if str(int(sel.id)) in b.db.remedies or sel.name=="英雄之书" else 3)
 ui.fit(text("group"+str(kind)),711,201,204,16,h.DIM)
 h.draw_string(h.font,Vector2(974,178),"持有  × %d"%count(sel.name),2,194,19,h.PAPER)
 h.rule(610,222,560)
 ui.body(g.texts.product(sel,"description"),611,253,554,17,3)
 if not can_target(sel):bag_info(h,sel)
 for n in (b.members().size() if can_target(sel) else 0):
  var m=actor(n)
  var y=334+62*n
  if n==recipient:h.box(591,y,595,50,Color("26465b96"))
  b.ring.face(h,m,Vector2(622,y+24),21)
  ui.fit(g.texts.unit(m),658,y+31,165,18,h.PAPER)
  for j in 2:
   var value=m.hp if j==0 else m.sp
   var cap=m.maxhp if j==0 else m.maxsp
   var x=839+j*169
   ui.fit(("体力 " if j==0 else "灵力 ")+"%d / %d"%[value,cap],x,y+20,155,16,h.PAPER)
   ui.gauge(x,y+30,142,value,cap,Color("f17478") if j==0 else Color("67cee9"))
 ui.fit(notice if notice!="" else (text("battle_only") if sel.occasion==1 else ""),613,580,541,17,h.GOLD)
 if bag_target:target_draw(h,false)

func store_key(r):
 return "%s/%d/%d"%[g.town.seller,r.kind,r.id]
func remaining(r):
 var s=b.state
 var initial=int(r.get("stock",0))
 if g.town.seller in ["network","souls"]:
  var id="27" if g.town.seller=="souls" else "5"
  return int(s.get("goods",{}).get(id,{}).get("%d/%d"%[r.kind,r.id],0))
 if g.interlude.rooms.stores.has(g.town.seller):
  var store={"41":"7","42":"6"}.get(g.town.seller,"")
  if store!="" and s.get("goods",{}).has(store):
   return int(s.goods[store].get("%d/%d"%[r.kind,r.id],0))
  return int(s.get("store_stock",{}).get(store_key(r),initial))
 var copies=0
 for rows in g.town.db.stores.values():
  if rows.any(func(a):return a.name==r.name):copies+=1
 if copies==1 and g.town.goods().any(func(a):return a.name==r.name):initial=int(s.shops.get(r.name,initial))
 return int(s.get("store_stock",{}).get(store_key(r),initial))
const SOUL="谜之魂体"
func funds():
 return count(SOUL) if g.town.seller=="souls" else int(b.state.gold)
func wares():
 if g.town.seller=="souls":
  # MOD script 150, price_equ rounds up using the original item price.
  var rows=g.town.goods()
  for i in rows.size():
   rows[i]=rows[i].duplicate()
   rows[i].price=ceili(float(rows[i].price)/product(SOUL).price)
  return rows
 if g.town.seller=="network":
  var goods=stock(true) if shop_sale else g.town.goods()
  for i in goods.size():
   var row=goods[i]
   if row.kind==0 and row.id>0 and row.id<400:
    goods[i]=row.duplicate()
    goods[i].price=int(row.price*1.5)
  return goods
 if shop_sale:return stock(true)
 var rows=g.town.goods().duplicate()
 for name in b.state.get("resale",{}).get(g.town.seller,[]):
  var r=product(name)
  if remaining(r)>0:rows.append(r)
 return rows
const SHOP_PICKER=Vector2(649,505)
const CRAFT_PICKER=Vector2(729,522)
func arrow_rect(origin,i):
 return Rect2(origin+Vector2(i*102,0),Vector2(40,36))

func next_quantity(current,step,maximum):
 return 1+posmod(current-1+step,maxi(1,maximum))

func limit(r):
 if shop_sale:
  var price=int(r.price/2)
  return mini(count(r.name),int((9999999-b.state.gold)/price)) if price>0 else count(r.name)
 var n=b.item_limit()-count(r.name)
 if r.price>0:n=mini(n,int(funds()/r.price))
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
  if not confirm_yes:
   g.effect("cancel_se")
   return
 if k==KEY_TAB:
  if t.seller=="souls":return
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
 if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  amount=next_quantity(amount,step,limit(r))
 if not ok:return
 if amount>limit(r):
  g.effect("buzzer_se")
  if shop_sale and s.gold+amount*int(r.price/2)>9999999:
   t.message=text("gold_limit")
   return
  if t.seller=="souls" and amount*r.price>funds():
   t.message="谜之魂体不足"
   return
  t.message=g.texts.text("shop/sold" if remaining(r)==0 else ("shop/poor" if s.gold<r.price*amount else "shop/limit"))
  return
 if not approved:
  t.message=""
  confirming=true
  confirm_yes=true
  g.effect("decision_se")
  return
 var delta=-amount if shop_sale else amount
 var price=int(r.price/2) if shop_sale else r.price
 var base=t.goods().filter(func(row):return row.name==r.name)
 var qty=remaining(base[0] if not base.is_empty() else r)
 b.gain(r.name,delta,int(r.id) if r.kind==0 else 0)
 if t.seller=="souls":b.gain(SOUL,-delta*price,132)
 else:b.gain_gold(-delta*price)
 if qty>=0:
  if not s.has("store_stock"):s.store_stock={}
  s.store_stock[store_key(r)]=mini(b.item_limit(),qty-delta)
  var store={"41":"7","42":"6","network":"5","souls":"27"}.get(t.seller,"")
  if store!="" and s.get("goods",{}).has(store):
   s.goods[store]["%d/%d"%[r.kind,r.id]]=s.store_stock[store_key(r)]
  elif not base.is_empty() and not g.interlude.rooms.stores.has(t.seller):
   s.shops[r.name]=s.store_stock[store_key(r)]
 if shop_sale and base.is_empty() and t.seller!="network":
  if not s.has("resale"):s.resale={}
  if not s.resale.has(t.seller):s.resale[t.seller]=[]
  if r.name not in s.resale[t.seller]:s.resale[t.seller].append(r.name)
 t.message=("已兑换 " if t.seller=="souls" else text("sold" if shop_sale else "bought"))+g.texts.item(r.name)+" × %d"%amount
 g.effect("shop_se")
 amount=1
 t.cursor=clampi(t.cursor,0,maxi(0,wares().size()-1))
var product_art
var preview_icon=""
var preview_texture

func shop_picture(h,icon,center,size):
 if icon=="":return
 if product_art==null:product_art=JSON.parse_string(FileAccess.get_file_as_string("res://art/ink/products.json"))
 if not product_art.has(icon):
  h.art(icon,center.x-size*.5,center.y-size*.5,size,size)
  return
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
 var barter=t.seller=="souls"
 if barter:
  ui.title("谜之魂体的交换","持有  %d 个谜之魂体"%funds(),"↑↓ 选择    ←→ 数量    确认 兑换    Esc 返回",595)
 else:ui.title("网络商店" if t.seller=="network" else g.texts.text("ui/stall_"+t.seller,g.texts.location(g.map_id,g.m.name)),text("sell" if shop_sale else "buy")+"     ·     "+g.texts.message("shop/gold",{"amount":int(s.gold)}),text("shop_help"),595)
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
 var total=int(cost)*int(amount)
 var balance=funds()+(total if shop_sale else -total)
 ui.quantity_picker(SHOP_PICKER,amount,limit(item))
 ui.fit("× %d"%cost,800,530,76,17,h.DIM)
 ui.fit(("收入 %d" if shop_sale else "支出 %d")%total,882,530,114,19,h.GOLD)
 ui.fit("余额 %d"%balance,1000,530,176,19,Color("ff9c98") if balance<0 else h.PAPER)
 ui.fit(t.message,650,578,514,18,h.GOLD)
 if confirming:
  h.box(0,0,1280,720,Color("06071caa"))
  ui.plate(405,248,470,224,true)
  ui.fit(g.texts.product(item)+"   × %d"%amount,447,306,388,24,h.GOLD)
  h.rule(447,327,386)
  ui.fit(("消耗 %d 个魂体      剩余 %d" if barter else "合计 %d 金币      余额 %d")%[total,balance],447,365,390,21,h.PAPER)
  ui.confirmation_buttons(self,"确认兑换" if barter else ("确认出售" if shop_sale else "确认购买"))

func confirm_rect(i):
 return Rect2(443+206*i,393,188,49)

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
   if id=="3":s.unlocked_assists["3"]=true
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
 if not s.has("title_modes"):s.title_modes={}
 s.title_modes[id]=g.difficulty.level(s)+1
 g.chronicle.sync(g)
 g.hud.achievements.append(id)
const TITLE_ICON="i境界石.png"
func reward_icon(id):
 var gift=rules.prizes.get(id,[])
 if gift.is_empty():return ""
 if gift[0] in ["ASSIST_ROLE_ID","LEVEL_UP_POINT","GOLD","TALENT_POINT","RECIPE_ID"]:return "i称号-"+gift[0]+".png"
 if gift[0]=="COMMON_EVENT_ID":return "i称号-COMMON_EVENT.png"
 if gift[0] not in ["ITEM_ID","ARMOR_ID"]:return ""
 var key=("Items/" if gift[0]=="ITEM_ID" else "Armors/")+str(int(gift[1]))
 return product(g.saves.catalog.get(key,"")).icon

func reward_text(id):
 var gift=rules.prizes.get(id,[])
 if gift.is_empty():return ""
 var n=int(gift[1])
 match gift[0]:
  "ITEM_ID","ARMOR_ID":
   var key=("Items/" if gift[0]=="ITEM_ID" else "Armors/")+str(n)
   return g.texts.item(g.saves.catalog.get(key,str(n)))+" × %d"%gift[2]
  "ASSIST_ROLE_ID":return text("aid")+g.texts.text("assist/%d/name"%n,str(n))+("、"+g.texts.text("assist/3/name","3") if id=="3" else "")
  "TALENT_POINT","GOLD","LEVEL_UP_POINT":return text(gift[0])+"  +%d"%n
 return ""
var book_slots=[]
func bestiary():
 if book_slots.is_empty():
  var found={}
  for group in b.db.groups.values():
   for e in group:
    var key=int(e.id)
    if not found.has(key):found[key]=e
  for id in rules.book_order:
   book_slots.append(found.get(int(id),{"id":int(id),"name":"","actions":[],"drops":[]}))
 return book_slots
func book_visible(e):
 return e.name!="" and book_rank(e.id)>0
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
func field_spell(skill):
 return int(skill.occasion) in [0,2] and int(skill.scope) in [3,5]

func skill_use(i,n,target):
 var a=actor(i)
 if n==a.skills.size() and b.knows_spark(a):
  if a.hp<=0 or b.ai.restriction(a)>0:return text("unusable")
  if a.sp<b.db.spark.cost:return g.texts.text("log/low_sp")
  var count_made=b.spark_quantity()
  if count_made<=0:return g.texts.text("log/spark_full")
  b.gain(b.db.spark.name,count_made)
  a.sp-=b.db.spark.cost
  b.remember_unit(a)
  g.effect("craft_se")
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
  var crafting=menu.tab=="物品制作"
  if crafting:
   for i in menu.CRAFT_GROUPS.size():
    if menu.craft_group_rect(i).has_point(pos):
     menu.select_craft_group(i)
     return true
   if menu.rows().is_empty():return true
   for i in 2:
    if arrow_rect(CRAFT_PICKER,i).has_point(pos):
     g.field_menu.focus=g.field_menu.CONTENT
     g.player_key(KEY_LEFT if i==0 else KEY_RIGHT)
     return true
  if menu.tab=="境界之力":return g.lessons.awakening.pointer(g,pos)
  if menu.tab=="图鉴收集" and menu.book_skill>=0:
   for i in menu.book_skills().size():
    if Rect2(73,130+i*46,485,43).has_point(pos):menu.book_skill=i
   return true
  var settings=menu.tab=="系统管理"
  var capacity=menu.CRAFT_PAGE if crafting else (11 if settings else 10)
  var first=int(menu.index/capacity)*capacity
  for j in range(first,mini(first+capacity,menu.rows().size())):
   if Rect2(73,(173 if crafting else 130)+(42 if settings else 46)*(j-first),485,39 if settings else 43).has_point(pos):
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
  for i in 4:
   if Rect2(80+i*111,129,103,36).has_point(pos):
    category=i
    bag_index=0
    notice=""
    g.hud.queue_redraw()
    return true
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
    if confirm_rect(j).has_point(pos):
     confirm_yes=j==0
     g.player_key(KEY_ENTER)
     break
   return true
  var t=g.town
  for i in 2:
   if arrow_rect(SHOP_PICKER,i).has_point(pos):
    g.player_key(KEY_LEFT if i==0 else KEY_RIGHT)
    return true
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

func profile_palette(a):
 if a.actor:
  match int(a.id):
   1,3:return ["a44446","f1af78"]
   2,4:return ["48305f","bf9cdb"]
   5:return ["246460","9edac6"]
 match int(a.id):
  9:return ["246460","9edac6"]
  12,13:return ["794069","ffbed7"]
  10:return ["88482f","f1bc71"]
  11:return ["803653","ef94bd"]
  22:return ["31274a","8974ad"]
  2:return ["51405e","c5ad9d"]
  14,174:return ["82572e","f5ce74"]
  1,21:return ["33294f","9687c6"]
  16:return ["943e35","ffae72"]
  80:return ["295380","91daf7"]
 return ["286577","94cfc8"]

func profile_paper(h,a):
 var palette=profile_palette(a)
 var silk=Color(palette[0])
 var light=Color(palette[1])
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
  if not g.hd.is_empty():
   b.ring.face(h,a,Vector2(1020,306),155)
  # The MOD profile canvas includes transparent space for the stats on the left.
  else:h.art("profile_"+a.name.strip_edges()+".png",440,130,760,490)
 elif int(a.id)==2 and b.opponents.handles(a) and not g.hd.is_empty():
  b.opponents.draw(h,a,0,Vector2(1010,612),458)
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

func bag_info(h,r):
 var ui=h.moon
 h.rule(610,333,560)
 if r.kind!=0:
  var part=0 if r.kind==1 else int(r.gear.kind)+1
  var effects=equipment_effects(equipment_data(r))
  if effects!="":ui.fit(effects,616,581,554,17,h.GOLD)
  var unit=b.stats(recipient)
  b.ring.face(h,unit,Vector2(641,376),26)
  ui.fit(g.texts.unit(unit),686,382,272,20,h.GOLD)
  var allowed=eligible(recipient,part,r)
  ui.fit("装备预览" if allowed else "无法装备",1037,382,142,17,h.DIM)
  if allowed:
   var future=preview(recipient,part,r)
   for i in 8:
    var key=["atk","pdef","mdef","eva","str","dex","agi","int"][i]
    ui.change(616+281*(i%2),437+34*(i/2),262,ui.label(key),int(unit[key]),int(future[key]))
  return
 var uses=[]
 for i in g.sys.recipe_ids():
  var recipe=g.sys.db.recipes[i]
  for need in recipe.needs:
   if need[0]==r.name:uses.append(i)
 if uses.size():
  h.txt(615,372,"相关配方   ·   %d"%uses.size(),19,h.GOLD)
  for i in mini(6,uses.size()):
   var x=615+i%2*277
   var y=390+i/2*53
   h.art(ui.dish_icon(uses[i]),x,y,48,42)
   ui.fit(g.texts.item(g.sys.db.recipes[uses[i]].name),x+58,y+30,209,17)
 else:
  h.skin.glow(890,437,107,Color("6eaac169"))
  h.skin.drift(680,356,420,156,18)
  if r.icon!="":h.art(r.icon,838,381,104,104)
  else:h.skin.moon(888,431,42)
  var caption="Enter   阅读英雄之书" if r.name=="英雄之书" else ("仅限战斗中使用" if r.occasion==1 else "当前无法直接使用")
  h.draw_string(h.font,Vector2(610,536),caption,1,560,18,h.DIM)

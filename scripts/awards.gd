extends RefCounted
# 287 / 288: 640x480 source layout centred on the widescreen canvas.
var groups=JSON.parse_string(FileAccess.get_file_as_string("res://assets/award_types.json"))
var category=0
var browsing=false
var details=false

func reset():
 category=0
 browsing=false
 details=false

func rows(g):
 var all=g.entries()
 if category==0:return all
 var result=[]
 var by_id={}
 for r in all:by_id[r[0]]=r
 for id in groups[category]:
  if by_id.has(id):result.append(by_id[id])
 return result

func pointer(g,pos):
 if details:
  details=false
 elif pos.x>=258 and pos.x<=480:
  for i in 4:
   if absf(pos.y-[134.,242.,471.,583.][i])<54.:
    category=i
    browsing=false
    g.page=0
    break
 elif pos.x>=505 and pos.x<1105 and pos.y>=27 and pos.y<699:
  var list=rows(g)
  var first=clampi(g.page-3,0,maxi(0,list.size()-4))
  var n=first+int((pos.y-27)/168.)
  if n<list.size():
   details=browsing and n==g.page
   browsing=true
   g.page=n
 g.hud.queue_redraw()
 return true

func input(g,k,step,ok):
 var list=rows(g)
 if details:
  if ok or k==KEY_ESCAPE:details=false
 elif k==KEY_ESCAPE:
  if browsing:browsing=false
  else:g.mode=g.back
 elif not browsing:
  if step:
   category=posmod(category+step,4)
   g.page=0
  if ok and not list.is_empty():
   browsing=true
   g.page=0
 elif not list.is_empty():
  if k in [KEY_Q,KEY_R]:step=4 if k==KEY_R else -4
  if step:g.page=posmod(g.page+step,list.size())
  if ok:details=true
 g.hud.queue_redraw()

# Popup and gallery share the original illustrated cards and the HD index.
func layer(h,name,x,y,alpha=1.):
 var tex=h.g.tex("award_"+name+".png")
 h.draw_texture_rect(tex,Rect2(Vector2(160+1.5*x,1.5*y),tex.get_size()*1.5),false,Color(Color.WHITE,alpha))

func prize(h,id,opacity,y=401,color=Color("102a44")):
 var icon=h.g.kit.reward_icon(id)
 var ink=Color(color,opacity)
 h.txt(310,y,"称号奖励",25,ink)
 if icon!="":h.art(icon,438,y-34,44,44,opacity)
 h.moon.fit(h.g.kit.reward_text(id),499,y,555,25,ink)

func popup(h,id,age):
 var alpha=smoothstep(0.,.15,age)
 var slide=480.*(1.-smoothstep(.12,.52,age))
 h.draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.32*alpha))
 layer(h,"GET_TITLE_REWARD",0,0,alpha)
 layer(h,"UP",slide,104,alpha)
 layer(h,"BOTTOM",-slide,298,alpha)
 var landing=36. if id=="211" else 96.
 var x=lerpf(480.,-8.,smoothstep(.48,1.22,age))+smoothstep(1.22,1.54,age)*(landing+8.)
 layer(h,"card"+id,x,126,alpha*smoothstep(.48,.67,age))
 prize(h,id,alpha*smoothstep(1.5,h.CARD_READY,age))

func draw(h):
 var g=h.g
 var list=rows(g)
 h.draw_rect(Rect2(0,0,1280,720),Color("0a1829"))
 layer(h,"scene",0,0)
 layer(h,"tab%d"%category,0,0)
 var total=g.rewards.size() if category==0 else groups[category].size()
 h.draw_string(h.font,Vector2(322,369),"%d/%d"%[list.size(),total],1,126,23,Color("a02330"))
 if list.is_empty():
  h.draw_string(h.font,Vector2(515,371),"尚未获得称号",1,548,28,Color("152f47"))
  return
 g.page=clampi(g.page,0,list.size()-1)
 var first=clampi(g.page-3,0,maxi(0,list.size()-4))
 for i in range(first,mini(first+4,list.size())):
  var y=18+(i-first)*112
  var id=list[i][0]
  h.art("award_card"+id+".png",505,y*1.5,600,165)
  if browsing and i==g.page:layer(h,"focus",226,y-4)
 if details:
  var r=list[g.page]
  h.draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.55))
  layer(h,"SHOW_TITLE_REWARD",0,0)
  layer(h,"UP_S",0,180)
  layer(h,"BOTTOM_S",0,305)
  var grades=g.combat.state.get("title_modes",{})
  var code=int(grades.get(str(r[0]),0)) if grades is Dictionary else 0
  var rank=["","   EASY","   NORMAL","   EXTRA"][clampi(code,0,3)]
  h.moon.fit("已获得  【"+r[1]+"】"+rank,310,337,740,26,Color("132a40"))
  prize(h,r[0],1.)

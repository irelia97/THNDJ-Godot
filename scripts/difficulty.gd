extends RefCounted

const LABELS=["简单","普通","挑战"]
var selected=1
var banners=[]
var opacity=[100.,255.,100.]

static func level(state):
 var switches=state.get("flags",{})
 if state.get("easy_mode",false) or switches.get("211",0)==1:return 0
 if state.get("challengemode",false) or switches.get("210",0)==1:return 2
 return 1

# Scene_Load_Ending (352) and chapter_info (329). A chapter card or the
# current build's end screen does not count as a complete ending.
static func eligible(s):
 if level(s)==0:return false
 var rounds=s.get("game_round",0)
 if (rounds is float or rounds is int) and rounds>=1 and rounds==floor(rounds):return true
 var ending=s.get("variables",{}).get("400",0)
 return s.get("flags",{}).get("455",0)==1 and (ending is int or ending is float) and ending>=1 and ending<=10 and ending==floor(ending)

static func incoming(state,amount):
 if level(state)!=0 or amount<1:return amount
 return maxi(1,roundi(amount*.5))

# 016:850-962. Chapter one enemies 1 and 2 have zero affinity for
# element 80. All others in this chapter have 100 percent.
func prepare(b,foe):
 var s=b.state
 var tier=level(s)
 if tier==0:
  foe.maxhp=maxi(1,int(foe.maxhp)/2)
  foe.agi=maxi(1,roundi(foe.agi*.5))
  return
 if tier!=2:return
 var cycle=int(s.get("game_round",0))
 var progress=int(s.variables.get("25",0))
 foe.level+=roundi(progress*(cycle+1)/10.)
 if int(foe.id) in [1,2]:return
 var effective=cycle*3+2
 var rate=1.+.05*(1+effective)
 var bonus=s.get("titles",{}).size()/maxi(1,14-effective)
 foe.maxhp=roundi(foe.maxhp*(rate+.01*bonus))
 for stat in ["maxsp","str","int","agi"]:foe[stat]=roundi(foe[stat]*rate)
 if b.is_boss(foe):
  for stat in ["pdef","mdef"]:foe[stat]+=roundi(progress*(.5+cycle*.1))

func open(g):
 selected=1
 opacity=[100.,255.,100.]
 if banners.is_empty():
  for file in ["mode_0","mode_1","mode_2","mode_grid"]:
   var image=Image.load_from_file("res://art/difficulty/"+file+".png")
   image.generate_mipmaps()
   banners.append(ImageTexture.create_from_image(image))
 g.stop_repeat()
 g.mode="difficulty"
 g.hud.queue_redraw()

func tick(dt):
 for i in 3:
  var active=i==selected
  opacity[i]=move_toward(opacity[i],255. if active else 100.,dt*40.*(55. if active else 20.))

func begin(g,tier):
 g.stop_repeat()
 g.title.se(2)
 g.combat.reset()
 g.town.init_state()
 var s=g.combat.state
 s.easy_mode=tier==0
 s.challengemode=tier==2
 s.flags["211"]=int(s.easy_mode)
 s.flags["210"]=int(s.challengemode)
 s.game_round=0
 g.slots.current=-1
 g.slots.seconds=0.
 g.slots.pending=""
 g.intro.begin()

func key(g,k):
 if k==KEY_ESCAPE:
  g.mode="title"
  g.title.se(1)
 elif k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A,KEY_DOWN,KEY_RIGHT,KEY_D,KEY_S]:
  selected=posmod(selected+(-1 if k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A] else 1),3)
  g.title.se(1)
 elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_Z]:
  if selected==2:g.slots.open(g,false)
  else:begin(g,selected)
 g.hud.queue_redraw()

func pointer(g,p):
 if Rect2(160,0,960,720).has_point(p):
  var idx=int(p.y/240)
  if selected==idx:key(g,KEY_ENTER)
  else:
   selected=idx
   g.title.se(1)
   g.hud.queue_redraw()
 elif Rect2(1120,200,160,320).has_point(p):key(g,KEY_ENTER)
 elif Rect2(1120,592,160,128).has_point(p):key(g,KEY_ESCAPE)
 elif p.x<160:key(g,KEY_UP if p.y<360 else KEY_DOWN)

func draw(h):
 h.moon.backdrop()
 h.box(160,0,960,720,Color.BLACK)
 for i in 3:
  h.draw_texture_rect(banners[i],Rect2(160,240*i,960,240),false,Color(1,1,1,opacity[i]/255.))
 h.draw_texture_rect(banners[3],Rect2(160,0,960,720),false)
 for x in [159,1121]:
  h.draw_line(Vector2(x,0),Vector2(x,720),Color("d6b777"),1.5)
  h.jewel(x,120+selected*240,9,h.GOLD)
 h.skin.moon(80,119,26)
 h.skin.butterfly(1200,119,20,-.25)
 for i in 4:
  h.draw_string(h.serif,Vector2(0,292+54*i),"选择难度"[i],1,160,35,h.PAPER)
  h.draw_string(h.serif,Vector2(1120,292+54*i),("选择存档" if selected==2 else "开始旅程")[i],1,160,30,h.GOLD)
 h.draw_string(h.font,Vector2(1120,502),"点击确认" if h.g.controls.touch else "ENTER",1,160,17,h.GOLD)
 h.draw_string(h.font,Vector2(0,657),"↑   ↓",1,160,23,h.DIM)
 h.draw_string(h.font,Vector2(1120,657),"返回" if h.g.controls.touch else "Esc  返回",1,160,18,h.DIM)
